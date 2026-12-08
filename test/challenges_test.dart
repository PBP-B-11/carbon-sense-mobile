import 'dart:async';
import 'dart:convert';

import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_style.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:carbon_sense_mobile/modules/shared/cs_theme.dart';
import 'package:flutter/material.dart';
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
          return jsonResponse({
            'stats': {
              'poin': 120,
              'streak': doneDays,
              'diikuti': joined ? 1 : 0,
              'selesai': 2,
              'lencana': 1,
              'total_lencana': 8,
            },
            'streak_at_risk': false,
            'active': joined
                ? {
                    'participation_id': 'part-1',
                    'challenge_id': '11111111-1111-1111-1111-111111111111',
                    'title': 'Pekan Tanpa Kendaraan Pribadi',
                    'started_at': '2026-11-29',
                    'done_days': doneDays,
                    'total_days': 7,
                    'percent': (doneDays * 100) ~/ 7,
                    'checked_today': checkedToday,
                  }
                : null,
          });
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
  const challengeId = '11111111-1111-1111-1111-111111111111';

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
        return jsonResponse({
          'stats': {
            'poin': 120,
            'streak': doneDays,
            'diikuti': 1,
            'selesai': 0,
            'lencana': 1,
            'total_lencana': 8,
          },
          'streak_at_risk': false,
          'active': {
            'participation_id': 'part-1',
            'challenge_id': challengeId,
            'title': 'Pekan Tanpa Kendaraan Pribadi',
            'started_at': startedAt,
            'done_days': doneDays,
            'total_days': 7,
            'percent': (doneDays * 100) ~/ 7,
            'checked_today': checkedToday,
          },
        });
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
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/challenges/':
          return jsonResponse(sampleChallenges);
        case '/api/v1/challenges/badges/':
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
        return jsonResponse({
          'stats': {
            'poin': 120,
            'streak': 1,
            'diikuti': 1,
            'selesai': 0,
            'lencana': 1,
            'total_lencana': 8,
          },
          'streak_at_risk': false,
          'active': {
            'participation_id': 'part-1',
            'challenge_id': challengeId,
            'title': 'Pekan Tanpa Kendaraan Pribadi',
            'started_at': '2026-11-29',
            'done_days': checkedIn ? 2 : 1,
            'total_days': 7,
            'percent': checkedIn ? 28 : 14,
            'checked_today': checkedIn,
          },
        });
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
        return jsonResponse({
          'stats': {
            'poin': 120,
            'streak': 1,
            'diikuti': 1,
            'selesai': 0,
            'lencana': 1,
            'total_lencana': 8,
          },
          'streak_at_risk': false,
          'active': {
            'participation_id': 'part-1',
            'challenge_id': challengeId,
            'title': 'Pekan Tanpa Kendaraan Pribadi',
            'started_at': '2026-11-29',
            'done_days': checkedIn ? 2 : 1,
            'total_days': 7,
            'percent': checkedIn ? 28 : 14,
            'checked_today': checkedIn,
          },
        });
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
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') {
        return jsonResponse(sampleChallenges);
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
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') {
        return jsonResponse(sampleChallenges);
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
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') {
        return jsonResponse(sampleChallenges);
      }
      if (request.url.path == '/api/v1/challenges/badges/') {
        return jsonResponse(sampleBadges);
      }
      return jsonResponse({'error': 'not found'}, 404);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChallengesPage(client: client, onSignIn: () => signInTaps++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(CsPrimaryButton, 'Masuk'));
    expect(signInTaps, 1);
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
