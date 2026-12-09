import 'dart:io' show HandshakeException;

import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_filters.dart';
import 'package:carbon_sense_mobile/modules/shared/cs_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();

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

  testWidgets('The sort menu sends the chosen sort to the server', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/challenges/') {
        queries.add(request.url.queryParameters);
        return jsonResponse(sampleChallenges);
      }
      return jsonResponse(sampleBadges);
    });
    await pumpGuest(tester, client);

    Future<void> pick(String label) async {
      await tester.scrollUntilVisible(
        find.byTooltip('Urutkan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Urutkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await pick('Poin tertinggi');
    expect(queries.last['sort'], 'poin');
    await pick('Durasi terpendek');
    expect(queries.last['sort'], 'durasi');
    await pick('Urutan default');
    expect(queries.last.containsKey('sort'), isFalse);
  });

  testWidgets('An HTML error page gives a generic message, not the HTML', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        '<html><body>Not found</body></html>',
        404,
        headers: {'content-type': 'text/html'},
      ),
    );
    await pumpGuest(tester, client);

    expect(find.text('Permintaan gagal. Coba lagi.'), findsOneWidget);
    expect(find.textContaining('<html>'), findsNothing);
  });

  testWidgets('A non-JSON success response is reported, not thrown', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        '<html>maintenance</html>',
        200,
        headers: {'content-type': 'text/html'},
      ),
    );
    await pumpGuest(tester, client);

    expect(tester.takeException(), isNull);
    expect(find.text('Respons server tidak dapat dibaca.'), findsOneWidget);
  });

  group('Events and gestures', () {
    // In the single file these tests came from, an earlier layout test had
    // already loaded the real fonts. Load them here; the group is last, so
    // the earlier tests still run without them.
    setUpAll(loadAppFonts);

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
    }

    testWidgets('Search waits until the user stops typing', (tester) async {
      final s = ServerState();
      await pumpGuest(tester, serverFor(s));
      s.listQueries.clear();

      await type(tester, 's');
      await tester.pump(const Duration(milliseconds: 150));
      await type(tester, 'sep');
      await tester.pump(const Duration(milliseconds: 150));
      await type(tester, 'sepeda');
      await tester.pump(
        challengeSearchDelay - const Duration(milliseconds: 50),
      );
      expect(s.listQueries, isEmpty, reason: 'still typing, nothing sent yet');

      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(s.listQueries, hasLength(1));
      expect(s.listQueries.single['q'], 'sepeda');
    });

    testWidgets('Pressing search sends at once and only once', (tester) async {
      final s = ServerState();
      await pumpGuest(tester, serverFor(s));
      s.listQueries.clear();

      await type(tester, 'listrik');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(s.listQueries, hasLength(1));

      // The pending wait was cancelled, so it does not fire a second time.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(s.listQueries, hasLength(1));
    });

    testWidgets('Clearing the search reloads the full list at once', (
      tester,
    ) async {
      final s = ServerState();
      await pumpGuest(tester, serverFor(s));
      await type(tester, 'listrik');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      s.listQueries.clear();

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(s.listQueries, hasLength(1));
      expect(s.listQueries.single.containsKey('q'), isFalse);
    });

    testWidgets('Swiping a tile to the right joins the challenge', (
      tester,
    ) async {
      final s = ServerState(joined: false, doneDays: 0);
      await pumpChallenges(tester, serverFor(s));
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        const Offset(320, 0),
      );
      await tester.pumpAndSettle();

      expect(s.posts, ['/api/v1/challenges/$challengeId/join/']);
      expect(find.text('Diikuti'), findsOneWidget);
      // The tile springs back instead of being removed.
      expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsWidgets);
    });

    testWidgets('A short swipe does nothing', (tester) async {
      final s = ServerState(joined: false, doneDays: 0);
      await pumpChallenges(tester, serverFor(s));
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        const Offset(60, 0),
      );
      await tester.pumpAndSettle();
      expect(s.posts, isEmpty);
    });

    testWidgets('A guest cannot swipe to join', (tester) async {
      final s = ServerState();
      await pumpGuest(tester, serverFor(s));
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        const Offset(320, 0),
      );
      await tester.pumpAndSettle();
      expect(s.posts, isEmpty);
    });

    testWidgets('A user who is already in a challenge cannot swipe', (
      tester,
    ) async {
      final s = ServerState(); // already doing the first challenge
      await pumpChallenges(tester, serverFor(s));
      await tester.scrollUntilVisible(
        find.text('Hemat Listrik Malam'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.drag(find.text('Hemat Listrik Malam'), const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(s.posts, isEmpty);
    });
  });
}
