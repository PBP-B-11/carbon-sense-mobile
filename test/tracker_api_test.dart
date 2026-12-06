import 'dart:convert';

import 'package:carbon_sense_mobile/core/api_client.dart';
import 'package:carbon_sense_mobile/core/session.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_api.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_models.dart';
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
    AppSession.token.value = 'abc123';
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

  tearDown(() => AppSession.token.value = null);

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
}
