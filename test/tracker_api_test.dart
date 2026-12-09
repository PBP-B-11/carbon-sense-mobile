import 'dart:convert';

import 'package:carbon_sense_mobile/core/api_client.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/activity.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/activity_type.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/dashboard.dart';
import 'package:carbon_sense_mobile/modules/tracker/services/tracker_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

// Bentuk respons mengikuti server: aktivitas memakai string desimal.
const activityJson = {
  'id': 7,
  'activity_type': 'beef',
  'description': 'Makan siang',
  'quantity': '150.00',
  'emission_kg': '4.4625',
  'date': '2026-11-30',
};

// Dashboard memakai angka JSON.
const dashboardJson = {
  'total_emissions': 12.5,
  'today_emissions': 4.4625,
  'week_emissions': 6.1,
  'average_daily_emissions': 0.8714,
  'period': 'week',
  'period_label': 'Minggu ini',
  'period_emissions': 6.1,
  'category_breakdown': [
    {
      'label': 'Transportasi',
      'icon': 'i-car',
      'emissions': 1.6375,
      'percentage': 26.84,
    },
    {'label': 'Listrik', 'icon': 'i-zap', 'emissions': 0, 'percentage': 0},
    {
      'label': 'Daging',
      'icon': 'i-utensils',
      'emissions': 4.4625,
      'percentage': 73.16,
    },
  ],
  'top_category': {
    'label': 'Daging',
    'icon': 'i-utensils',
    'emissions': 4.4625,
    'percentage': 73.16,
  },
  'daily_chart': [
    {
      'date': '2026-11-30',
      'label': 'Sen',
      'emissions': 6.1,
      'height': 190,
      'is_future': false,
    },
    {
      'date': '2026-12-01',
      'label': 'Sel',
      'emissions': 0,
      'height': 4,
      'is_future': true,
    },
  ],
};

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) reply;
  late TrackerApi api;

  setUp(() {
    AuthSession.token.value = 'abc123';
    requests = [];
    api = TrackerApi(
      ApiClient(
        MockClient((request) async {
          requests.add(request);
          return reply(request);
        }),
      ),
    );
  });

  tearDown(() => AuthSession.token.value = null);

  test('dashboard parses numbers, categories and chart', () async {
    reply = (_) => jsonResponse(dashboardJson);

    final dashboard = await api.dashboard(TrackerPeriod.month);

    expect(requests.single.url.path, '/api/v1/tracker/dashboard/');
    expect(requests.single.url.queryParameters, {'period': 'month'});
    expect(requests.single.headers['Authorization'], 'Token abc123');
    expect(dashboard.period, TrackerPeriod.week);
    expect(dashboard.periodEmissions, 6.1);
    expect(dashboard.todayEmissions, 4.4625);
    expect(dashboard.categories.map((c) => c.label), [
      'Transportasi',
      'Listrik',
      'Daging',
    ]);
    expect(dashboard.categories[1].emissions, 0);
    expect(dashboard.topCategory?.label, 'Daging');
    expect(dashboard.chart.last.isFuture, isTrue);
    expect(dashboard.chart.first.date, DateTime(2026, 11, 30));
  });

  test('dashboard without emissions has no top category', () async {
    reply = (_) => jsonResponse({...dashboardJson, 'top_category': null});

    expect((await api.dashboard(TrackerPeriod.week)).topCategory, isNull);
  });

  test('activities page parses decimal strings and pagination', () async {
    reply = (_) => jsonResponse({
      'count': 21,
      'next': 'http://x/api/v1/tracker/activities/?page=2',
      'previous': null,
      'results': [activityJson],
    });

    final page = await api.activities();
    final activity = page.results.single;

    expect(requests.single.url.queryParameters, {'page': '1'});
    expect(page.count, 21);
    expect(page.hasMore, isTrue);
    expect(activity.id, 7);
    expect(activity.type, ActivityType.beef);
    expect(activity.type.unit, 'g');
    expect(activity.quantity, 150);
    expect(activity.emissionKg, 4.4625);
    expect(activity.date, DateTime(2026, 11, 30));
  });

  test('estimate sends the form fields and returns kg CO2e', () async {
    reply = (_) => jsonResponse({
      'estimate': {'co2e': 1.6375, 'co2e_unit': 'kg'},
    });

    final co2e = await api.estimate(
      ActivityInput(
        type: ActivityType.carTravel,
        quantity: 12.5,
        date: DateTime(2026, 11, 3),
        description: '  ke kampus ',
      ),
    );

    expect(co2e, 1.6375);
    expect(requests.single.method, 'POST');
    expect(requests.single.url.path, '/api/v1/tracker/estimate/');
    expect(jsonDecode(requests.single.body), {
      'activity_type': 'car_travel',
      'quantity': '12.50',
      'date': '2026-11-03',
      'description': 'ke kampus',
    });
  });

  test('create, update and delete hit the right endpoints', () async {
    reply = (request) => switch (request.method) {
      'POST' => jsonResponse(activityJson, 201),
      'PUT' => jsonResponse({...activityJson, 'quantity': '200.00'}),
      _ => http.Response('', 204),
    };
    final input = ActivityInput(
      type: ActivityType.beef,
      quantity: 150,
      date: DateTime(2026, 11, 30),
    );

    final created = await api.create(input);
    final updated = await api.update(created.id, created.toInput());
    await api.delete(created.id);

    expect(requests.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/v1/tracker/activities/',
      'PUT /api/v1/tracker/activities/7/',
      'DELETE /api/v1/tracker/activities/7/',
    ]);
    expect(updated.quantity, 200);
  });

  test('validation errors surface per field', () async {
    reply = (_) => jsonResponse({
      'quantity': ['Quantity must be greater than zero.'],
    }, 400);

    final input = ActivityInput(
      type: ActivityType.electricity,
      quantity: 0,
      date: DateTime(2026, 11, 30),
    );

    await expectLater(
      api.create(input),
      throwsA(
        isA<ApiException>().having(
          (e) => e.fieldError('quantity'),
          'quantity error',
          'Quantity must be greater than zero.',
        ),
      ),
    );
  });

  test('an unexpected response shape becomes a readable error', () async {
    reply = (_) => jsonResponse({'estimate': null});

    await expectLater(
      api.estimate(
        ActivityInput(
          type: ActivityType.chicken,
          quantity: 100,
          date: DateTime(2026, 11, 30),
        ),
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Respons server tidak dapat dibaca.',
        ),
      ),
    );
  });
}
