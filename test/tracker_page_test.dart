import 'dart:convert';

import 'package:carbon_sense_mobile/core/session.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const dashboardJson = {
  'total_emissions': 12.5,
  'today_emissions': 4.5,
  'week_emissions': 6.1,
  'average_daily_emissions': 0.87,
  'period': 'month',
  'period_label': 'Bulan ini',
  'period_emissions': 12.5,
  'category_breakdown': <Object>[],
  'top_category': null,
  'daily_chart': <Object>[],
};

Map<String, Object> activity(int id) => {
  'id': id,
  'activity_type': 'car_travel',
  'description': '',
  'quantity': '$id.00',
  'emission_kg': '1.5000',
  'date': '2026-12-0$id',
};

Map<String, Object?> activitiesJson(int count) => {
  'count': count,
  'next': count > 20 ? 'http://x/api/v1/tracker/activities/?page=2' : null,
  'previous': null,
  'results': [for (var id = 1; id <= count && id <= 5; id++) activity(id)],
};

// Server palsu: dashboard dan riwayat dibalas sesuai path.
http.Response Function(http.Request) server({int activities = 1}) =>
    (request) => request.url.path.endsWith('/activities/')
    ? jsonResponse(activitiesJson(activities))
    : jsonResponse(dashboardJson);

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) reply;
  late http.Client client;

  setUp(() {
    AppSession.token.value = null;
    requests = [];
    reply = server();
    client = MockClient((request) async {
      requests.add(request);
      return reply(request);
    });
  });

  tearDown(() => AppSession.token.value = null);

  Future<void> pumpTracker(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TrackerPage(client: client)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('guests see a sign-in prompt and no requests are made', (
    tester,
  ) async {
    await pumpTracker(tester);

    expect(find.text('Dashboard emisi'), findsOneWidget);
    expect(find.text('Masuk untuk mulai mencatat'), findsOneWidget);
    expect(requests, isEmpty);
  });

  testWidgets('signed-in users load the monthly dashboard with their token', (
    tester,
  ) async {
    AppSession.token.value = 'abc123';
    await pumpTracker(tester);

    expect(requests.map((r) => r.url.path), [
      '/api/v1/tracker/dashboard/',
      '/api/v1/tracker/activities/',
    ]);
    expect(requests.first.url.queryParameters, {'period': 'month'});
    expect(
      requests.map((r) => r.headers['Authorization']),
      everyElement('Token abc123'),
    );
    expect(find.text('Masuk untuk mulai mencatat'), findsNothing);
    expect(find.text('Riwayat terbaru'), findsOneWidget);
    expect(find.text('Naik mobil 1 km'), findsOneWidget);
  });

  testWidgets('a failed load shows the error and retries', (tester) async {
    AppSession.token.value = 'abc123';
    reply = (_) => http.Response('', 503);
    await pumpTracker(tester);

    expect(
      find.text('Server sedang tidak tersedia. Coba lagi.'),
      findsOneWidget,
    );

    reply = server();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(requests, hasLength(4));
    expect(find.text('Server sedang tidak tersedia. Coba lagi.'), findsNothing);
  });

  testWidgets('signing out elsewhere returns to the sign-in prompt', (
    tester,
  ) async {
    AppSession.token.value = 'abc123';
    await pumpTracker(tester);
    expect(find.text('Masuk untuk mulai mencatat'), findsNothing);

    AppSession.token.value = null;
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk mulai mencatat'), findsOneWidget);
  });

  testWidgets('signing in from the Tracker tab shares the session', (
    tester,
  ) async {
    reply = (request) => request.url.path == '/api/v1/auth/login/'
        ? jsonResponse({'token': 'fresh-token', 'username': 'rizki'})
        : server()(request);
    await pumpTracker(tester);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Carbon Sense'), findsOneWidget);

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(field('Nama pengguna'), 'rizki');
    await tester.enterText(field('Kata sandi'), 'kata-sandi-tes');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(AppSession.token.value, 'fresh-token');
    expect(find.text('Dashboard emisi'), findsOneWidget);
    expect(requests.map((r) => r.url.path), [
      '/api/v1/auth/login/',
      '/api/v1/tracker/dashboard/',
      '/api/v1/tracker/activities/',
    ]);
    expect(requests.last.headers['Authorization'], 'Token fresh-token');
  });

  testWidgets('accounts without activities see the empty state', (
    tester,
  ) async {
    AppSession.token.value = 'abc123';
    reply = server(activities: 0);
    await pumpTracker(tester);

    expect(find.text('Belum ada aktivitas'), findsOneWidget);
    expect(find.text('Rincian per kategori'), findsNothing);
    expect(find.text('Riwayat terbaru'), findsNothing);
  });

  testWidgets('recent history shows only the latest three', (tester) async {
    AppSession.token.value = 'abc123';
    reply = server(activities: 5);
    await pumpTracker(tester);
    await tester.scrollUntilVisible(find.text('Naik mobil 3 km'), 200);

    expect(find.text('Naik mobil 1 km'), findsOneWidget);
    expect(find.text('Naik mobil 2 km'), findsOneWidget);
    expect(find.text('Naik mobil 3 km'), findsOneWidget);
    expect(find.text('Naik mobil 4 km'), findsNothing);
  });

  testWidgets('the add button opens the activity sheet', (tester) async {
    AppSession.token.value = 'abc123';
    await pumpTracker(tester);

    await tester.tap(find.text('Tambah aktivitas'));
    await tester.pumpAndSettle();

    expect(find.text('Catat aktivitas'), findsOneWidget);
    expect(find.text('Jarak tempuh'), findsOneWidget);
  });

  testWidgets('quick chips open the sheet on that activity', (tester) async {
    AppSession.token.value = 'abc123';
    reply = server(activities: 0);
    await pumpTracker(tester);
    expect(find.text('Tambah aktivitas'), findsNothing);

    await tester.tap(find.text('Listrik'));
    await tester.pumpAndSettle();

    expect(find.text('Catat aktivitas'), findsOneWidget);
    expect(find.text('Pemakaian listrik'), findsOneWidget);
  });
}
