import 'dart:async';
import 'dart:convert';

import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/services/challenges_api.dart';
import 'package:carbon_sense_mobile/modules/challenges/state/challenges_controller.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// What the fake server in the level-4 tests currently holds.
class ServerState {
  ServerState({this.joined = true, this.doneDays = 1});

  bool joined;
  int doneDays;
  bool checkedToday = false;
  int postStatus = 200;

  /// When set, POST replies wait for it.
  Completer<void>? gate;

  /// When set, list replies wait for it.
  Completer<void>? listGate;
  bool listDown = false;
  bool badgesDown = false;

  final posts = <String>[];
  final listQueries = <Map<String, String>>[];
}

/// The platform channel used by flutter_secure_storage.
const secureStorageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

/// Registers the setUp / tearDown every challenges test file needs: a silent
/// secure-storage mock, and a signed-out [AuthSession] after each test.
/// Call it first in each test file's main().
void installChallengesTestHooks() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
  });
  tearDown(() {
    AuthSession.token.value = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });
}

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
MockClient guestClient({int badgesStatus = 200}) => MockClient((request) async {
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

/// A signed-in user with no active challenge. [onPost] answers every POST
/// (join / check-in / leave); [progressFails] makes the progress call fail.
MockClient noActiveClient({
  http.Response Function(http.Request)? onPost,
  bool Function()? progressFails,
}) => MockClient((request) async {
  if (request.method == 'POST') {
    return onPost!(request);
  }
  return switch (request.url.path) {
    '/api/v1/challenges/' => jsonResponse(sampleChallenges),
    '/api/v1/challenges/badges/' => jsonResponse(sampleBadges),
    '/api/v1/challenges/progress/' =>
      progressFails?.call() == true
          ? jsonResponse({'error': 'down'}, 500)
          : jsonResponse(progressJson(joined: false, doneDays: 0)),
    _ => jsonResponse({'error': 'not found'}, 404),
  };
});

/// Opens the detail page of the challenge called [title] from the list.
Future<void> openDetail(WidgetTester tester, String title) async {
  await tester.scrollUntilVisible(
    find.text(title),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // The list builds items slightly ahead of the screen, so a found item can
  // still be below the visible area.
  await tester.ensureVisible(find.text(title));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
  expect(find.text('Detail tantangan'), findsOneWidget);
}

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

// ---- Level-4 features: optimistic UI, cache, debounce, gestures, tablet.

/// A tiny fake server with state, so a join / check-in really changes what
/// the next GET returns. [gate] holds every POST reply until the test
/// completes it, which lets a test look at the screen while a request is
/// still in flight.
MockClient serverFor(ServerState s) => MockClient((request) async {
  final path = request.url.path;
  if (request.method == 'POST') {
    s.posts.add(path);
    await s.gate?.future;
    if (s.postStatus != 200) {
      return jsonResponse({'error': 'down'}, s.postStatus);
    }
    if (path.endsWith('/join/')) s.joined = true;
    if (path.endsWith('/leave/')) s.joined = false;
    if (path.endsWith('/checkin/')) {
      s.doneDays++;
      s.checkedToday = true;
    }
    return jsonResponse({'message': 'Berhasil.', 'data': {}});
  }
  switch (path) {
    case '/api/v1/challenges/':
      s.listQueries.add(request.url.queryParameters);
      await s.listGate?.future;
      if (s.listDown) return jsonResponse({'error': 'down'}, 500);
      return jsonResponse([
        {
          ...sampleChallenges[0],
          'is_joined': s.joined,
          'participants': 14 + (s.joined ? 1 : 0),
        },
        sampleChallenges[1],
      ]);
    case '/api/v1/challenges/badges/':
      if (s.badgesDown) return jsonResponse({'error': 'down'}, 500);
      return jsonResponse(sampleBadges);
    case '/api/v1/challenges/progress/':
      return jsonResponse(
        progressJson(
          joined: s.joined,
          doneDays: s.doneDays,
          checkedToday: s.checkedToday,
        ),
      );
  }
  return jsonResponse({'error': 'not found'}, 404);
});

ChallengesController controllerFor(ServerState s) {
  final controller = ChallengesController(ChallengesApi(serverFor(s)));
  addTearDown(controller.dispose);
  return controller;
}

void useTablet(WidgetTester tester, {double width = 1024, double h = 768}) {
  tester.view.physicalSize = Size(width, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
