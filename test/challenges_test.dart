import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;

import 'package:carbon_sense_mobile/modules/challenges/models/challenge_models.dart';
import 'package:carbon_sense_mobile/modules/challenges/screens/challenge_badges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_progress_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_style.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:carbon_sense_mobile/modules/shared/cs_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (_) async => null);
  });
  tearDown(() {
    AuthSession.token.value = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, null);
  });

  http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
    jsonEncode(data),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  final sampleChallenges = [
    {
      'id': '11111111-1111-1111-1111-111111111111',
      'title': 'Pekan Tanpa Kendaraan Pribadi',
      'description': 'Gunakan transportasi umum atau sepeda selama 7 hari.',
      'category': 'transportasi',
      'category_display': 'Transportasi',
      'duration_days': 7,
      'points': 100,
      'estimated_saving_kg': 12.5,
      'badge': 'Komuter Hijau',
      'icon': 'bike',
      'tone': 'moss',
      'participants': 14,
      'is_joined': false,
    },
    {
      'id': '22222222-2222-2222-2222-222222222222',
      'title': 'Hemat Listrik Malam',
      'description': 'Matikan perangkat elektronik yang tidak terpakai.',
      'category': 'energi',
      'category_display': 'Energi',
      'duration_days': 5,
      'points': 60,
      'estimated_saving_kg': 4.0,
      'badge': null,
      'icon': 'zap',
      'tone': 'amber',
      'participants': 8,
      'is_joined': false,
    },
  ];

  final sampleBadges = [
    {
      'id': 'aaaa1111-1111-1111-1111-111111111111',
      'name': 'Komuter Hijau',
      'requirement': 'Selesaikan Pekan Tanpa Kendaraan Pribadi',
      'icon': 'bike',
      'tone': 'moss',
      'earned_at': '2026-11-29T10:00:00Z',
    },
    {
      'id': 'bbbb2222-2222-2222-2222-222222222222',
      'name': 'Hijau 7 hari',
      'requirement': 'Check-in 7 hari berturut-turut',
      'icon': 'flame',
      'tone': 'amber',
      'earned_at': null,
    },
  ];

  const challengeId = '11111111-1111-1111-1111-111111111111';

  /// Progress JSON of a user doing the first sample challenge, or of a user
  /// with no active challenge when [joined] is false.
  Map<String, dynamic> progressJson({
    int doneDays = 1,
    bool checkedToday = false,
    bool joined = true,
    String startedAt = '2026-11-29',
  }) => {
    'stats': {'poin': 120, 'streak': doneDays},
    'streak_at_risk': false,
    'active': joined
        ? {
            'challenge_id': challengeId,
            'title': 'Pekan Tanpa Kendaraan Pribadi',
            'started_at': startedAt,
            'done_days': doneDays,
            'total_days': 7,
            'percent': (doneDays * 100) ~/ 7,
            'checked_today': checkedToday,
          }
        : null,
  };

  /// A signed-out server: public challenges and badges only.
  MockClient guestClient({int badgesStatus = 200}) =>
      MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/challenges/':
            return jsonResponse(sampleChallenges);
          case '/api/v1/challenges/badges/':
            return badgesStatus == 200
                ? jsonResponse(sampleBadges)
                : jsonResponse({'error': 'boom'}, badgesStatus);
        }
        return jsonResponse({'error': 'not found'}, 404);
      });

  /// Shows the page for a guest and waits for the first load.
  Future<void> pumpGuest(
    WidgetTester tester,
    MockClient client, {
    VoidCallback? onSignIn,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChallengesPage(client: client, onSignIn: onSignIn),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Guest can view challenges, open C3 badges, and filter category',
    (tester) async {
      final recordedQueries = <Map<String, String>>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/challenges/') {
          recordedQueries.add(request.url.queryParameters);
          final kategori = request.url.queryParameters['kategori'];
          final filtered = kategori == null || kategori.isEmpty
              ? sampleChallenges
              : sampleChallenges
                    .where((c) => c['category'] == kategori)
                    .toList();
          return jsonResponse(filtered);
        }
        if (request.url.path == '/api/v1/challenges/badges/') {
          return jsonResponse(sampleBadges);
        }
        return jsonResponse({'error': 'not found'}, 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChallengesPage(client: client)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tantangan hijau'), findsOneWidget);
      expect(find.text('Modul 3, Eco-Challenges'), findsOneWidget);
      expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
      expect(find.text('Komuter Hijau'), findsOneWidget);

      // Navigate to C3 Lencana screen
      await tester.tap(find.text('1 dari 2 · Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.text('Sudah didapat & terkunci'), findsOneWidget);
      expect(find.text('1 dari 2 didapat'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      // Filter by Energi
      final verticalList = find.byType(Scrollable).first;
      final energiChip = find.widgetWithText(ChoiceChip, 'Energi');
      await tester.scrollUntilVisible(
        energiChip,
        200,
        scrollable: verticalList,
      );
      await tester.tap(energiChip);
      await tester.pumpAndSettle();

      expect(recordedQueries.last['kategori'], 'energi');
      expect(find.text('Hemat Listrik Malam'), findsOneWidget);
      expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsNothing);
    },
  );

  testWidgets(
    'Authenticated user can join via C2 detail, check in on C1, and leave',
    (tester) async {
      AuthSession.token.value = 'test-token-123';

      var joined = false;
      var checkedToday = false;
      var doneDays = 0;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/challenges/') {
          return jsonResponse([
            {...sampleChallenges[0], 'is_joined': joined},
          ]);
        }
        if (path == '/api/v1/challenges/badges/') {
          return jsonResponse(sampleBadges);
        }
        if (path == '/api/v1/challenges/progress/') {
          return jsonResponse(
            progressJson(
              doneDays: doneDays,
              checkedToday: checkedToday,
              joined: joined,
            ),
          );
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/join/') {
          joined = true;
          return jsonResponse({
            'status': 'success',
            'message': 'Kamu mengikuti "Pekan Tanpa Kendaraan Pribadi".',
          });
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/checkin/') {
          checkedToday = true;
          doneDays = 1;
          return jsonResponse({
            'status': 'success',
            'completed': false,
            'message': 'Check-in hari ini tercatat.',
            'data': {
              'done_days': 1,
              'total_days': 7,
              'percent': 14,
              'completed': false,
              'badge': null,
              'badge_earned': null,
              'streak_badges': <String>[],
              'points_earned': 0,
              'total_points': 120,
              'streak': 1,
            },
          });
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/leave/') {
          joined = false;
          checkedToday = false;
          doneDays = 0;
          return jsonResponse({
            'status': 'success',
            'message': 'Kamu berhenti dari "Pekan Tanpa Kendaraan Pribadi".',
          });
        }
        return jsonResponse({'error': 'not found'}, 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChallengesPage(client: client)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('120'), findsOneWidget);
      expect(find.text('0 aktif'), findsOneWidget);

      // Open C2 detail page by tapping challenge card
      final verticalList = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: verticalList,
      );
      await tester.tap(find.text('Pekan Tanpa Kendaraan Pribadi'));
      await tester.pumpAndSettle();

      expect(find.text('Detail tantangan'), findsOneWidget);
      await tester.tap(find.text('Ikuti Tantangan'));
      await tester.pumpAndSettle();

      // Joining keeps the detail open and shows the new progress in place.
      expect(find.text('Detail tantangan'), findsOneWidget);
      expect(find.text('0 dari 7 hari'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveChallengeCard), findsOneWidget);

      // Check-in from C1 active card
      await tester.scrollUntilVisible(
        find.text('Check-in hari ini'),
        -200,
        scrollable: verticalList,
      );
      await tester.tap(find.text('Check-in hari ini'));
      await tester.pumpAndSettle();

      expect(find.text('1 dari 7 hari'), findsOneWidget);
      expect(find.text('Sudah check-in hari ini'), findsOneWidget);

      // Leave from the C2 detail bottom bar
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      expect(find.text('Detail tantangan'), findsOneWidget);
      expect(find.text('H1'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Berhenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Berhenti'));
      await tester.pumpAndSettle();

      // Leaving keeps the detail open, now offering to join again.
      expect(find.text('Detail tantangan'), findsOneWidget);
      expect(find.text('Ikuti Tantangan'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('0 aktif'),
        -200,
        scrollable: verticalList,
      );
      expect(find.text('0 aktif'), findsOneWidget);
    },
  );

  // ---- Helpers for an authenticated user who already has an active challenge.

  MockClient activeClient({
    required int doneDays,
    required String startedAt,
    bool checkedToday = false,
    http.Response Function()? onCheckIn,
  }) {
    return MockClient((request) async {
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
          progressJson(
            doneDays: doneDays,
            checkedToday: checkedToday,
            startedAt: startedAt,
          ),
        );
      }
      if (path == '/api/v1/challenges/$challengeId/checkin/' &&
          onCheckIn != null) {
        return onCheckIn();
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
  }

  Future<void> pumpChallenges(WidgetTester tester, MockClient client) async {
    AuthSession.token.value = 'test-token-123';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChallengesPage(client: client)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapCheckIn(WidgetTester tester) async {
    final button = find.text('Check-in hari ini');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  testWidgets('Repeated check-in (409) shows the server message', (
    tester,
  ) async {
    final client = activeClient(
      doneDays: 1,
      startedAt: '2026-11-29',
      onCheckIn: () => jsonResponse({
        'error': 'Kamu sudah check-in hari ini.',
        'data': {'done_days': 1, 'total_days': 7, 'completed': false},
      }, 409),
    );
    await pumpChallenges(tester, client);

    await tapCheckIn(tester);

    expect(find.text('Kamu sudah check-in hari ini.'), findsOneWidget);
    // The active card stays in place; nothing was marked as checked in.
    expect(find.byType(ActiveChallengeCard), findsOneWidget);
    expect(find.text('Sudah check-in hari ini'), findsNothing);
  });

  testWidgets('Rate-limited check-in (429) shows the wait message', (
    tester,
  ) async {
    final client = activeClient(
      doneDays: 1,
      startedAt: '2026-11-29',
      onCheckIn: () => jsonResponse({
        'error': 'Terlalu banyak permintaan. Silakan tunggu beberapa saat.',
        'status': 'rate_limited',
        'retry_after_seconds': 60,
      }, 429),
    );
    await pumpChallenges(tester, client);

    await tapCheckIn(tester);

    expect(
      find.text('Terlalu banyak permintaan. Silakan tunggu beberapa saat.'),
      findsOneWidget,
    );
    expect(find.text('Sudah check-in hari ini'), findsNothing);
  });

  testWidgets('Expired token (401) on check-in signs the user out', (
    tester,
  ) async {
    final client = activeClient(
      doneDays: 1,
      startedAt: '2026-11-29',
      onCheckIn: () => jsonResponse({'detail': 'Token tidak valid.'}, 401),
    );
    await pumpChallenges(tester, client);

    await tapCheckIn(tester);

    expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
    expect(AuthSession.token.value, isNull);
  });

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

  testWidgets('Failed badges request does not hide the challenge list', (
    tester,
  ) async {
    await pumpGuest(tester, guestClient(badgesStatus: 500));

    expect(
      find.text(
        'Sebagian data gagal dimuat. Tarik ke bawah untuk memuat ulang.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Hemat Listrik Malam'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hemat Listrik Malam'), findsOneWidget);
  });

  testWidgets('Failed progress request keeps the list and flags the gap', (
    tester,
  ) async {
    AuthSession.token.value = 'test-token-123';
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/challenges/':
          return jsonResponse(sampleChallenges);
        case '/api/v1/challenges/badges/':
          return jsonResponse(sampleBadges);
        case '/api/v1/challenges/progress/':
          return jsonResponse({'error': 'boom'}, 500);
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChallengesPage(client: client)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Muat ulang'), findsOneWidget);
    expect(AuthSession.token.value, 'test-token-123');
    await tester.scrollUntilVisible(
      find.text('Hemat Listrik Malam'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hemat Listrik Malam'), findsOneWidget);
  });

  testWidgets('Checking in reloads quietly without a full-page spinner', (
    tester,
  ) async {
    final release = Completer<void>();
    var checkedIn = false;
    var progressCalls = 0;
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
        progressCalls++;
        // Hold the reload that follows the check-in.
        if (checkedIn) await release.future;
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
            'badge_earned': null,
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

    final button = find.text('Check-in hari ini');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // The reload is still in flight, yet the list and active card stay put.
    expect(progressCalls, 2);
    expect(find.byType(ActiveChallengeCard), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsWidgets);

    release.complete();
    await tester.pumpAndSettle();
    expect(find.text('2 dari 7 hari'), findsOneWidget);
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

  testWidgets('Search clear button follows the typed text', (tester) async {
    await pumpGuest(tester, guestClient());

    final field = find.byType(TextField);
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byTooltip('Hapus pencarian'), findsNothing);
    await tester.enterText(field, 'listrik');
    await tester.pump();
    expect(find.byTooltip('Hapus pencarian'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus pencarian'), findsNothing);
  });

  testWidgets('Badges announce whether they are earned or locked', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGuest(tester, guestClient());

    expect(
      find.bySemanticsLabel(RegExp('Komuter Hijau, sudah didapat')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Hijau 7 hari, masih terkunci')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Guest banner offers a direct sign-in', (tester) async {
    var signInTaps = 0;
    await pumpGuest(tester, guestClient(), onSignIn: () => signInTaps++);

    await tester.tap(find.widgetWithText(CsPrimaryButton, 'Masuk'));
    expect(signInTaps, 1);
  });

  testWidgets('Malformed server data shows an error instead of hanging', (
    tester,
  ) async {
    // Entries that are not objects are skipped, so the good one still shows.
    var body = <Object>['junk', sampleChallenges[0]];
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') return jsonResponse(body);
      return jsonResponse(sampleBadges);
    });
    await pumpGuest(tester, client);
    expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsOneWidget);

    // A field of the wrong type is reported, not thrown as a crash.
    body = [
      {'id': 'x', 'title': 5},
    ];
    await tester.pumpWidget(const SizedBox());
    await pumpGuest(tester, client);
    expect(find.text('Respons server tidak dapat dibaca.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('A revoked token on the public list signs out into guest mode', (
    tester,
  ) async {
    // The server rejects a bad token with 401 even on public endpoints.
    final requests = <bool>[]; // did each challenges request carry a token?
    final client = MockClient((request) async {
      final hasToken = request.headers.containsKey('Authorization');
      if (request.url.path == '/api/v1/challenges/') requests.add(hasToken);
      if (hasToken) return jsonResponse({'detail': 'Invalid token.'}, 401);
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    AuthSession.token.value = 'revoked-token';
    await pumpGuest(tester, client);

    expect(AuthSession.token.value, isNull);
    expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
    expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsNothing);
    expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsOneWidget);
    // One rejected attempt with the token, then exactly one guest reload.
    expect(requests, [true, false]);
  });

  testWidgets('A token revoked mid-session is cleared on pull to refresh', (
    tester,
  ) async {
    var revoked = false;
    final client = MockClient((request) async {
      final hasToken = request.headers.containsKey('Authorization');
      if (revoked && hasToken) {
        return jsonResponse({'detail': 'Invalid token.'}, 401);
      }
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        '/api/v1/challenges/progress/' => jsonResponse(progressJson()),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);
    expect(find.text('Tantangan saya'), findsOneWidget);

    revoked = true;
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(AuthSession.token.value, isNull);
    expect(find.text('Tantangan saya'), findsNothing);
    expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
  });

  testWidgets('A guest 401 does not sign out or loop', (tester) async {
    // Without a token there is nothing to sign out of: show the error once.
    var calls = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') calls++;
      return jsonResponse({'detail': 'Authentication required.'}, 401);
    });
    await pumpGuest(tester, client);

    expect(calls, 1);
    expect(
      find.text('Silakan masuk terlebih dahulu untuk mengakses fitur ini.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('A TLS error shows the retry card instead of a spinner', (
    tester,
  ) async {
    // IOClient does not wrap HandshakeException (captive-portal Wi-Fi, wrong
    // device clock), so it used to leave the spinner running forever.
    var fail = true;
    final client = MockClient((request) async {
      if (fail) throw const HandshakeException('bad certificate');
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpGuest(tester, client);

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.text('Koneksi gagal. Periksa internet dan coba lagi.'),
      findsOneWidget,
    );

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsOneWidget);
  });

  testWidgets('A successful join with an odd message still reloads', (
    tester,
  ) async {
    var joined = false;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/challenges/') {
        return jsonResponse([
          {...sampleChallenges[0], 'is_joined': joined},
        ]);
      }
      if (path == '/api/v1/challenges/badges/') {
        return jsonResponse(sampleBadges);
      }
      if (path == '/api/v1/challenges/progress/') {
        return jsonResponse(progressJson(joined: joined, doneDays: 0));
      }
      if (path == '/api/v1/challenges/$challengeId/join/') {
        joined = true;
        return jsonResponse({'message': 123}); // not text
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
    await pumpChallenges(tester, client);
    expect(find.text('0 aktif'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Ikuti'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Ikuti'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Berhasil mengikuti tantangan.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('1 aktif'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1 aktif'), findsOneWidget);
  });

  testWidgets('A successful check-in with an odd body still reloads', (
    tester,
  ) async {
    var checked = false;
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
        return jsonResponse(progressJson(checkedToday: checked));
      }
      if (path == '/api/v1/challenges/$challengeId/checkin/') {
        checked = true;
        return jsonResponse({'message': 123, 'data': 'oops'});
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
    await pumpChallenges(tester, client);

    await tapCheckIn(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Check-in berhasil.'), findsOneWidget);
    // The reload ran, so the button now reflects the server state.
    expect(find.text('Sudah check-in hari ini'), findsOneWidget);
  });

  for (final failing in ['badges', 'list']) {
    testWidgets('Sign-out never keeps the previous user\'s data ($failing '
        'request fails)', (tester) async {
      var guestFails = false;
      final client = MockClient((request) async {
        final isGuest = !request.headers.containsKey('Authorization');
        if (isGuest && guestFails) {
          final path = request.url.path;
          if ((failing == 'badges' && path.endsWith('/badges/')) ||
              (failing == 'list' && path == '/api/v1/challenges/')) {
            return jsonResponse({'error': 'boom'}, 500);
          }
        }
        return switch (request.url.path) {
          '/api/v1/challenges/' => jsonResponse(sampleChallenges),
          '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
          '/api/v1/challenges/progress/' => jsonResponse(progressJson()),
          _ => jsonResponse({'error': 'not found'}, 404),
        };
      });
      await pumpChallenges(tester, client);
      // The signed-in user sees their badges and points.
      expect(find.text('Komuter Hijau'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);

      guestFails = true;
      AuthSession.token.value = null; // sign out
      await tester.pumpAndSettle();

      // A guest on a shared device must not see the previous user's badges.
      expect(find.text('Komuter Hijau'), findsNothing);
      expect(find.text('120'), findsNothing);
      expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
    });
  }

  testWidgets('A silent reload keeps the same user\'s data when it fails', (
    tester,
  ) async {
    var down = false;
    final client = MockClient((request) async {
      if (down && request.url.path.endsWith('/badges/')) {
        return jsonResponse({'error': 'boom'}, 500);
      }
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        '/api/v1/challenges/progress/' => jsonResponse(progressJson()),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);
    expect(find.text('Komuter Hijau'), findsOneWidget);

    down = true;
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    // Same account: the notice appears and the badges already loaded stay
    // (they moved further down, so scroll to them).
    expect(find.textContaining('Sebagian data gagal'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Komuter Hijau'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Komuter Hijau'), findsOneWidget);
  });

  // ---- Layout: narrow screens and large text must not overflow.

  /// The test font draws every letter as a wide square, which exaggerates
  /// overflows. Load the app's real fonts so layout tests match a phone.
  Future<void> loadAppFonts() async {
    for (final family in ['Fraunces', 'Figtree']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
      await loader.load();
    }
  }

  void useScreen(WidgetTester tester, {double width = 390, double scale = 1}) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  testWidgets('Seven day dots fit on a 320dp wide screen', (tester) async {
    await loadAppFonts();
    useScreen(tester, width: 320);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: ChallengeProgressCard(
              active: ActiveChallengeProgress(
                challengeId: challengeId,
                title: 'x',
                doneDays: 3,
                totalDays: 7,
                percent: 42,
                checkedToday: false,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    for (var day = 1; day <= 7; day++) {
      expect(find.text('H$day'), findsOneWidget);
    }
  });

  for (final scale in [1.5, 2.0]) {
    testWidgets('Badges summary wraps at text scale $scale', (tester) async {
      await loadAppFonts();
      useScreen(tester, scale: scale);
      await tester.pumpWidget(
        MaterialApp(
          home: ChallengeBadgesPage(
            badges: [for (final b in sampleBadges) ChallengeBadge.fromJson(b)],
            points: 12500,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('12500 poin'), findsOneWidget);
    });

    testWidgets('Signed-in page has no overflow at text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, width: 320, scale: scale);
      await pumpChallenges(
        tester,
        activeClient(doneDays: 3, startedAt: '2026-11-29'),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ActiveChallengeCard), findsOneWidget);
    });
  }

  for (final scale in [1.5, 2.0]) {
    testWidgets('Detail page has no overflow at 320dp, text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, width: 320, scale: scale);
      await pumpChallenges(
        tester,
        activeClient(doneDays: 3, startedAt: '2026-11-29'),
      );
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();

      // The progress card sits below the tall hero, so scroll down to it.
      await tester.scrollUntilVisible(
        find.byType(ChallengeProgressCard),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ChallengeProgressCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.3, 1.5, 2.0]) {
    testWidgets('Badge requirement text is not cut off at text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, scale: scale);
      const requirement =
          'Check-in 7 hari berturut-turut tanpa terlewat satu hari pun';
      await tester.pumpWidget(
        MaterialApp(
          home: ChallengeBadgesPage(
            badges: [
              for (var i = 0; i < 6; i++)
                ChallengeBadge.fromJson({
                  'name': 'Hijau 7 hari',
                  'requirement': requirement,
                  'icon': 'flame',
                  'earned_at': i < 2 ? '2026-11-29' : null,
                }),
            ],
            points: 0,
          ),
        ),
      );

      // The grid cell gives the text a fixed height; the text must fit it.
      final text = tester.renderObject<RenderParagraph>(
        find.text(requirement).first,
      );
      final needed = text.getMaxIntrinsicHeight(text.size.width);
      expect(text.size.height, greaterThanOrEqualTo(needed - 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('A failing secure storage still signs out on a revoked token', (
    tester,
  ) async {
    // Clearing the saved token can throw (e.g. a broken Android keystore).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (call) async {
          if (call.method == 'delete') {
            throw PlatformException(code: 'keystore', message: 'broken');
          }
          return null;
        });
    final client = MockClient((request) async {
      if (request.headers.containsKey('Authorization')) {
        return jsonResponse({'detail': 'Invalid token.'}, 401);
      }
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    AuthSession.token.value = 'revoked-token';
    await pumpGuest(tester, client);

    expect(tester.takeException(), isNull);
    expect(AuthSession.token.value, isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
    expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsOneWidget);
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

  test('Challenge icons from the server map to dedicated icons', () {
    // Every icon name used by the seeded Django catalogue and badges.
    const seeded = [
      'award',
      'bike',
      'leaf',
      'sprout',
      'sun',
      'train-front',
      'utensils',
      'zap',
    ];
    final fallback = challengeIconData('unknown-icon');
    for (final name in seeded) {
      expect(
        challengeIconData(name),
        isNot(fallback),
        reason: 'icon "$name" falls back to the generic trophy',
      );
    }
    expect(challengeIconData('sun'), Icons.wb_sunny_outlined);
  });
}
