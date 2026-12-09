import 'dart:async';

import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_progress_card.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();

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

  testWidgets('A streak at risk shows the warning on the active card', (
    tester,
  ) async {
    final client = MockClient((request) async {
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        '/api/v1/challenges/progress/' => jsonResponse({
          ...progressJson(),
          'streak_at_risk': true,
        }),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);

    expect(
      find.text('Streak berisiko putus! Lakukan check-in hari ini.'),
      findsOneWidget,
    );
  });

  testWidgets('A failed silent reload keeps the list and explains why', (
    tester,
  ) async {
    var listDown = false;
    final client = MockClient((request) async {
      if (listDown && request.url.path == '/api/v1/challenges/') {
        return jsonResponse({'error': 'down'}, 500);
      }
      return switch (request.url.path) {
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        '/api/v1/challenges/progress/' => jsonResponse(
          progressJson(joined: false, doneDays: 0),
        ),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);

    listDown = true;
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    // The notice replaces nothing: the challenges are still there.
    expect(
      find.text(
        'Server sedang tidak tersedia. Coba lagi. Menampilkan data tersimpan.',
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

  testWidgets('A 401 on progress alone signs the user out', (tester) async {
    final client = MockClient((request) async {
      return switch (request.url.path) {
        '/api/v1/challenges/progress/' => jsonResponse({
          'detail': 'Invalid token.',
        }, 401),
        '/api/v1/challenges/' => jsonResponse(sampleChallenges),
        '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
        _ => jsonResponse({'error': 'not found'}, 404),
      };
    });
    await pumpChallenges(tester, client);

    expect(AuthSession.token.value, isNull);
    expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
  });

  group('Optimistic screen', () {
    // In the single file these tests came from, an earlier layout test had
    // already loaded the real fonts. Load them here; this group and the test
    // after it come last, so the earlier tests still run without them.
    setUpAll(loadAppFonts);

    testWidgets('Check-in changes the card before the server answers', (
      tester,
    ) async {
      final s = ServerState()..gate = Completer<void>();
      await pumpChallenges(tester, serverFor(s));
      expect(find.text('1 dari 7 hari'), findsOneWidget);

      await tapCheckIn(tester);
      // Still waiting for the server, but the card already shows the result.
      expect(s.posts, hasLength(1));
      expect(find.text('2 dari 7 hari'), findsOneWidget);
      expect(find.text('Sudah check-in hari ini'), findsOneWidget);

      s.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('2 dari 7 hari'), findsOneWidget);
    });

    testWidgets('A refused check-in goes back and says why', (tester) async {
      final s = ServerState()
        ..gate = Completer<void>()
        ..postStatus = 500;
      await pumpChallenges(tester, serverFor(s));

      await tapCheckIn(tester);
      expect(find.text('2 dari 7 hari'), findsOneWidget);

      s.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('1 dari 7 hari'), findsOneWidget);
      expect(find.text('Check-in hari ini'), findsOneWidget);
      expect(find.text('Server sedang tidak tersedia. Coba lagi.'), findsOne);
    });

    testWidgets('Joining shows "Diikuti" and the new count at once', (
      tester,
    ) async {
      final s = ServerState(joined: false, doneDays: 0)
        ..gate = Completer<void>();
      await pumpChallenges(tester, serverFor(s));
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('7 hari · 14 peserta'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Ikuti').first);
      await tester.pumpAndSettle();

      expect(find.text('Diikuti'), findsOneWidget);
      expect(find.text('7 hari · 15 peserta'), findsOneWidget);
      // The "my challenge" section is further up the page.
      await tester.scrollUntilVisible(
        find.text('1 aktif'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 aktif'), findsOneWidget);

      // The server confirms: what was predicted stays on screen.
      s.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('1 aktif'), findsOneWidget);
    });

    testWidgets('The detail page and the list share one state', (tester) async {
      final s = ServerState(joined: false, doneDays: 0);
      await pumpChallenges(tester, serverFor(s));
      await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');
      expect(find.text('14 peserta'), findsOneWidget);

      await tester.tap(find.text('Ikuti Tantangan'));
      await tester.pumpAndSettle();

      // The detail page, not only the list behind it, shows the new count and
      // the progress of the challenge that was just joined.
      expect(find.text('15 peserta'), findsOneWidget);
      expect(find.byType(ChallengeProgressCard), findsOneWidget);
      expect(find.text('Berhenti'), findsOneWidget);
    });
  });

  testWidgets('A failing secure storage still signs out on a revoked token', (
    tester,
  ) async {
    // Clearing the saved token can throw (e.g. a broken Android keystore).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async {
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
}
