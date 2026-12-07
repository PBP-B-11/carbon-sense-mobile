import 'dart:convert';

import 'package:carbon_sense_mobile/core/api_client.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_api.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_history.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_models.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

final today = DateUtils.dateOnly(DateTime.now());

Map<String, Object> item(
  int id,
  String type,
  String quantity,
  String kg,
  int daysAgo,
) => {
  'id': id,
  'activity_type': type,
  'description': '',
  'quantity': quantity,
  'emission_kg': kg,
  'date': formatApiDate(today.subtract(Duration(days: daysAgo))),
};

final page1 = {
  'count': 4,
  'next': 'http://x/api/v1/tracker/activities/?page=2',
  'previous': null,
  'results': [
    item(1, 'car_travel', '15.00', '3.2000', 0),
    item(2, 'electricity', '4.00', '1.9000', 0),
    item(3, 'chicken', '150.00', '0.7000', 1),
  ],
};

final page2 = {
  'count': 4,
  'next': null,
  'previous': 'http://x/api/v1/tracker/activities/?page=1',
  'results': [item(4, 'beef', '200.00', '6.8000', 3)],
};

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) reply;
  bool? result;

  setUp(() {
    AuthSession.token.value = 'abc123';
    requests = [];
    result = null;
    reply = (request) => request.url.queryParameters['page'] == '2'
        ? jsonResponse(page2)
        : jsonResponse(page1);
  });

  tearDown(() => AuthSession.token.value = null);

  Future<void> openHistory(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = TrackerApi(
      ApiClient(
        MockClient((request) async {
          requests.add(request);
          return reply(request);
        }),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await showTrackerHistory(context, api),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  // Chip filter ada di baris yang bisa digeser; geser dulu sebelum diketuk.
  Future<void> tapFilter(WidgetTester tester, String label) async {
    final chip = find.text(label).first;
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  String heading(int daysAgo) =>
      formatDayHeading(today.subtract(Duration(days: daysAgo)), today);

  testWidgets('groups the first page by day with daily totals', (tester) async {
    await openHistory(tester);

    expect(find.text('Riwayat aktivitas'), findsOneWidget);
    expect(requests.single.url.queryParameters, {'page': '1'});
    expect(find.text(heading(0)), findsOneWidget);
    expect(heading(0), startsWith('Hari ini · '));
    expect(find.text('5,1 kg'), findsOneWidget);
    expect(find.text(heading(1)), findsOneWidget);
    expect(heading(1), startsWith('Kemarin · '));
    expect(find.text('0,7 kg'), findsWidgets);
    expect(find.text('Naik mobil 15 km'), findsOneWidget);
    expect(find.text('Daging sapi 200 g'), findsNothing);
  });

  testWidgets('loads the next page until everything is shown', (tester) async {
    await openHistory(tester);

    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();

    expect(requests.last.url.queryParameters, {'page': '2'});
    expect(find.text('Daging sapi 200 g'), findsOneWidget);
    expect(find.text(heading(3)), findsOneWidget);
    expect(find.text('Semua aktivitas sudah tampil.'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });

  testWidgets('filter chips narrow the list by category', (tester) async {
    await openHistory(tester);

    await tapFilter(tester, 'Makanan');
    expect(find.text('Daging ayam 150 g'), findsOneWidget);
    expect(find.text('Naik mobil 15 km'), findsNothing);
    expect(find.text(heading(0)), findsNothing);

    await tapFilter(tester, 'Listrik');
    expect(find.text('Listrik 4 kWh'), findsOneWidget);
    expect(find.text('Daging ayam 150 g'), findsNothing);

    await tapFilter(tester, 'Semua');
    expect(find.text('Naik mobil 15 km'), findsOneWidget);
  });

  testWidgets('an empty filter says so once everything is loaded', (
    tester,
  ) async {
    reply = (_) => jsonResponse(page2);
    await openHistory(tester);

    await tapFilter(tester, 'Listrik');

    expect(find.text('Belum ada aktivitas Listrik.'), findsOneWidget);
  });

  testWidgets('editing reloads the list and reports a change', (tester) async {
    final base = reply;
    reply = (request) => request.method == 'PUT'
        ? jsonResponse(item(1, 'car_travel', '20.00', '3.7000', 0))
        : base(request);
    await openHistory(tester);

    await tester.tap(find.text('Naik mobil 15 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(requests.map((r) => '${r.method} ${r.url.query}'), [
      'GET page=1',
      'PUT ',
      'GET page=1',
    ]);
    expect(find.text('Perubahan disimpan'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('going back without changes reports none', (tester) async {
    await openHistory(tester);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat aktivitas'), findsNothing);
    expect(result, isFalse);
  });

  testWidgets('a failed page can be retried', (tester) async {
    reply = (_) => http.Response('', 503);
    await openHistory(tester);
    expect(
      find.text('Server sedang tidak tersedia. Coba lagi.'),
      findsOneWidget,
    );

    reply = (_) => jsonResponse(page2);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Daging sapi 200 g'), findsOneWidget);
  });

  testWidgets('an expired session closes the history', (tester) async {
    await openHistory(tester);

    AuthSession.token.value = null;
    await tester.pumpAndSettle();

    expect(find.text('Riwayat aktivitas'), findsNothing);
  });

  group('swipe to delete', () {
    Iterable<String> deletes() =>
        requests.where((r) => r.method == 'DELETE').map((r) => r.url.path);

    setUp(() {
      final base = reply;
      reply = (request) =>
          request.method == 'DELETE' ? http.Response('', 204) : base(request);
    });

    Future<void> swipe(WidgetTester tester, String title) async {
      await tester.drag(find.text(title), const Offset(-500, 0));
      await tester.pumpAndSettle();
    }

    testWidgets('Batal keeps the activity', (tester) async {
      await openHistory(tester);
      await swipe(tester, 'Naik mobil 15 km');

      expect(find.text('Hapus aktivitas ini?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Naik mobil 15 km'), findsOneWidget);
      expect(deletes(), isEmpty);
    });

    testWidgets('Hapus removes it and deletes after the snackbar', (
      tester,
    ) async {
      await openHistory(tester);
      await swipe(tester, 'Naik mobil 15 km');

      final today = formatShortDate(DateTime.now());
      expect(
        find.text(
          '"Naik mobil 15 km" pada $today (3,2 kg CO₂e) akan dihapus dari '
          'riwayat dan total emisimu.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Naik mobil 15 km'), findsNothing);
      expect(find.text('Aktivitas dihapus'), findsOneWidget);
      expect(find.text('Naik mobil 15 km, $today.'), findsOneWidget);
      // Hari ini sekarang hanya berisi aktivitas listrik.
      expect(find.text('1,9 kg'), findsWidgets);
      expect(deletes(), isEmpty);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(deletes(), ['/api/v1/tracker/activities/1/']);
    });

    testWidgets('Urungkan brings it back without deleting', (tester) async {
      await openHistory(tester);
      await swipe(tester, 'Naik mobil 15 km');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Naik mobil 15 km'), findsOneWidget);
      expect(deletes(), isEmpty);
    });

    testWidgets('a failed delete puts the activity back', (tester) async {
      final base = reply;
      reply = (request) =>
          request.method == 'DELETE' ? http.Response('', 503) : base(request);
      await openHistory(tester);
      await swipe(tester, 'Listrik 4 kWh');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Listrik 4 kWh'), findsOneWidget);
      expect(
        find.text('Gagal menghapus. Server sedang tidak tersedia. Coba lagi.'),
        findsOneWidget,
      );
    });

    testWidgets('going back sends a pending delete first', (tester) async {
      await openHistory(tester);
      await swipe(tester, 'Naik mobil 15 km');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(deletes(), isEmpty);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(deletes(), ['/api/v1/tracker/activities/1/']);
      expect(find.text('Riwayat aktivitas'), findsNothing);
      expect(result, isTrue);
    });

    testWidgets('the edit sheet button deletes with the same undo', (
      tester,
    ) async {
      await openHistory(tester);
      await tester.tap(find.text('Listrik 4 kWh'));
      await tester.pumpAndSettle();

      final delete = find.text('Hapus aktivitas');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Listrik 4 kWh'), findsNothing);
      expect(find.text('Aktivitas dihapus'), findsOneWidget);
      expect(deletes(), isEmpty);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(deletes(), ['/api/v1/tracker/activities/2/']);
    });
  });

  testWidgets('a hint explains tap to edit and swipe to delete', (
    tester,
  ) async {
    const hint = 'Ketuk untuk mengubah · geser ke kiri untuk menghapus';
    reply = (_) => jsonResponse(page2);
    await openHistory(tester);
    expect(find.text(hint), findsOneWidget);

    // Tidak ada baris yang bisa digeser, jadi petunjuknya disembunyikan.
    await tapFilter(tester, 'Listrik');
    expect(find.text('Belum ada aktivitas Listrik.'), findsOneWidget);
    expect(find.text(hint), findsNothing);
  });
}
