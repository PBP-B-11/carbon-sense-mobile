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

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) reply;
  late http.Client client;

  setUp(() {
    AppSession.token.value = null;
    requests = [];
    reply = (_) => jsonResponse(dashboardJson);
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

    final request = requests.single;
    expect(request.url.path, '/api/v1/tracker/dashboard/');
    expect(request.url.queryParameters, {'period': 'month'});
    expect(request.headers['Authorization'], 'Token abc123');
    expect(find.text('Masuk untuk mulai mencatat'), findsNothing);
  });

  testWidgets('a failed load shows the error and retries', (tester) async {
    AppSession.token.value = 'abc123';
    reply = (_) => http.Response('', 503);
    await pumpTracker(tester);

    expect(
      find.text('Server sedang tidak tersedia. Coba lagi.'),
      findsOneWidget,
    );

    reply = (_) => jsonResponse(dashboardJson);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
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
        : jsonResponse(dashboardJson);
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
    ]);
    expect(requests.last.headers['Authorization'], 'Token fresh-token');
  });
}
