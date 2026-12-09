import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:carbon_sense_mobile/modules/shared/cs_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();

  testWidgets('Detail shows one day dot per day with today marked', (
    tester,
  ) async {
    // Two check-ins done: dots 1-2 done, 3 is today.
    final today = DateTime.now();
    final started = DateTime(today.year, today.month, today.day - 2);
    final client = activeClient(doneDays: 2, startedAt: isoDate(started));
    await pumpChallenges(tester, client);

    await tester.ensureVisible(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();

    for (var i = 1; i <= 7; i++) {
      expect(find.text('H$i'), findsOneWidget, reason: 'day $i');
    }

    // Two finished days + the check icon inside the check-in button.
    expect(find.byIcon(Icons.check), findsNWidgets(3));
    // Exactly one dashed "today" marker.
    expect(find.byType(CsDashedCircle), findsOneWidget);
    expect(find.text('2 dari 7 hari'), findsOneWidget);
    expect(find.text('Berhenti'), findsOneWidget);
  });

  testWidgets('Today dot disappears once today is checked in', (tester) async {
    final today = DateTime.now();
    final started = DateTime(today.year, today.month, today.day - 2);
    final client = activeClient(
      doneDays: 3,
      startedAt: isoDate(started),
      checkedToday: true,
    );
    await pumpChallenges(tester, client);

    await tester.ensureVisible(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();

    expect(find.byType(CsDashedCircle), findsNothing);
    expect(find.text('Sudah check-in hari ini'), findsOneWidget);
  });

  testWidgets('Check-in from the detail keeps it open and updates progress', (
    tester,
  ) async {
    var checkedIn = false;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/challenges/') {
        return jsonResponse([
          {...sampleChallenges[0], 'is_joined': true},
        ]);
      }
      if (path == '/api/v1/challenges/badges/') {
        return jsonResponse(sampleBadges);
      }
      if (path == '/api/v1/challenges/progress/') {
        return jsonResponse(
          progressJson(doneDays: checkedIn ? 2 : 1, checkedToday: checkedIn),
        );
      }
      if (path == '/api/v1/challenges/$challengeId/checkin/') {
        checkedIn = true;
        return jsonResponse({
          'status': 'success',
          'completed': false,
          'message': 'Check-in hari ini tercatat.',
          'data': {
            'done_days': 2,
            'total_days': 7,
            'percent': 28,
            'completed': false,
            'badge': null,
            'badge_earned': 'Komuter Hijau',
            'streak_badges': <String>[],
            'points_earned': 0,
            'total_points': 120,
            'streak': 1,
          },
        });
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
    await pumpChallenges(tester, client);

    await tester.ensureVisible(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    expect(find.text('1 dari 7 hari'), findsOneWidget);

    await tester.tap(find.text('Check-in hari ini'));
    await tester.pumpAndSettle();

    expect(find.text('Detail tantangan'), findsOneWidget);
    expect(find.text('2 dari 7 hari'), findsOneWidget);
    expect(find.text('Sudah check-in hari ini'), findsOneWidget);
    expect(find.textContaining('Lencana baru: Komuter Hijau'), findsOneWidget);
  });

  testWidgets('Cancelling the leave dialog sends nothing to the server', (
    tester,
  ) async {
    final posts = <String>[];
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        posts.add(request.url.path);
        return jsonResponse({'message': 'ok'});
      }
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse([
          {...sampleChallenges[0], 'is_joined': true},
        ]),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        '/api/v1/challenges/progress/' => jsonResponse(progressJson()),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);
    await tester.ensureVisible(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Berhenti'));
    await tester.pumpAndSettle();
    expect(find.text('Berhenti dari tantangan?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Berhenti dari tantangan?'), findsNothing);
    expect(find.text('Detail tantangan'), findsOneWidget);
    expect(posts, isEmpty);
  });

  testWidgets('A refused join in the detail shows the server message', (
    tester,
  ) async {
    final client = noActiveClient(
      onPost: (_) =>
          jsonResponse({'error': 'Kamu sudah mengikuti tantangan lain.'}, 400),
    );
    await pumpChallenges(tester, client);
    await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');

    await tester.tap(find.text('Ikuti Tantangan'));
    await tester.pumpAndSettle();

    expect(find.text('Kamu sudah mengikuti tantangan lain.'), findsOneWidget);
    expect(AuthSession.token.value, isNotNull);
    expect(find.text('Detail tantangan'), findsOneWidget);
  });

  testWidgets('A revoked token during a join signs out in the detail', (
    tester,
  ) async {
    final client = noActiveClient(
      onPost: (_) => jsonResponse({'detail': 'Invalid token.'}, 401),
    );
    await pumpChallenges(tester, client);
    await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');

    await tester.tap(find.text('Ikuti Tantangan'));
    await tester.pumpAndSettle();

    expect(AuthSession.token.value, isNull);
    expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
    expect(find.text('Masuk untuk mengikuti tantangan ini.'), findsOneWidget);
  });

  testWidgets('If progress cannot be refreshed after a join, detail closes', (
    tester,
  ) async {
    var progressDown = false;
    final client = noActiveClient(
      onPost: (_) {
        progressDown = true;
        return jsonResponse({'message': 'Kamu mengikuti tantangan ini.'});
      },
      progressFails: () => progressDown,
    );
    await pumpChallenges(tester, client);
    await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');

    await tester.tap(find.text('Ikuti Tantangan'));
    await tester.pumpAndSettle();

    // Showing stale buttons would be worse than closing the page.
    expect(find.text('Detail tantangan'), findsNothing);
    expect(find.text('Tantangan tersedia'), findsOneWidget);
  });

  testWidgets('Share copies an invitation to the clipboard', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpGuest(tester, guestClient());
    await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');

    await tester.tap(find.byTooltip('Bagikan'));
    await tester.pumpAndSettle();

    expect(copied.single, contains('Pekan Tanpa Kendaraan Pribadi'));
    expect(find.text('Ajakan disalin ke clipboard.'), findsOneWidget);
  });

  testWidgets('Detail page switches to the guest view after sign-out', (
    tester,
  ) async {
    await pumpChallenges(
      tester,
      activeClient(doneDays: 1, startedAt: '2026-11-29'),
    );
    await tester.ensureVisible(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActiveChallengeCard));
    await tester.pumpAndSettle();
    expect(find.text('Check-in hari ini'), findsOneWidget);

    AuthSession.token.value = null;
    await tester.pumpAndSettle();

    expect(find.text('Check-in hari ini'), findsNothing);
    expect(find.text('Mulai tantangan ini'), findsNothing);
    expect(find.text('Masuk untuk mengikuti tantangan ini.'), findsOneWidget);
  });
}
