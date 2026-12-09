import 'dart:convert';

import 'package:carbon_sense_mobile/core/api_client.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/activity.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/activity_type.dart';
import 'package:carbon_sense_mobile/modules/tracker/screens/activity_form_sheet.dart';
import 'package:carbon_sense_mobile/modules/tracker/services/tracker_api.dart';
import 'package:carbon_sense_mobile/modules/tracker/utils/format.dart';
import 'package:carbon_sense_mobile/modules/tracker/utils/parse.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

late List<http.Request> requests;
late http.Response Function(http.Request) reply;
ActivitySheetResult? sheetResult;

Map<String, Object> savedJson({String quantity = '15.00'}) => {
  'id': 9,
  'activity_type': 'car_travel',
  'description': 'Ke kampus',
  'quantity': quantity,
  'emission_kg': '2.7800',
  'date': '2026-12-05',
};

// Server palsu: estimasi, simpan baru, dan ubah dibalas sesuai path.
http.Response fakeServer(http.Request request) => switch (request.url.path) {
  '/api/v1/tracker/estimate/' => estimateOf(3.2),
  '/api/v1/tracker/activities/' => jsonResponse(savedJson(), 201),
  _ => jsonResponse(savedJson(quantity: '20.00')),
};

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

http.Response estimateOf(double kg) => jsonResponse({
  'estimate': {'co2e': kg, 'co2e_unit': 'kg'},
});

Future<void> openSheet(
  WidgetTester tester, {
  ActivityType initialType = ActivityType.carTravel,
  Activity? editing,
}) async {
  sheetResult = null;
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => sheetResult = await showActivitySheet(
              context,
              initialType: initialType,
              editing: editing,
              api: TrackerApi(
                ApiClient(
                  MockClient((request) async {
                    requests.add(request);
                    return reply(request);
                  }),
                ),
              ),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

Finder quantityField() => find.byType(TextFormField).first;

void main() {
  setUp(() {
    requests = [];
    reply = (_) => estimateOf(3.2);
  });

  test('quantities accept commas and follow the server limits', () {
    expect(parseQuantity('12,5'), 12.5);
    expect(parseQuantity('12.5'), 12.5);
    expect(parseQuantity(' 150 '), 150);
    expect(parseQuantity('1,2,3'), isNull);
    expect(parseQuantity(''), isNull);

    expect(validateQuantity(''), 'Isi jumlahnya dulu.');
    expect(validateQuantity('abc'), 'Masukkan angka, misalnya 12,5.');
    expect(validateQuantity('0'), 'Jumlah harus lebih dari nol.');
    expect(validateQuantity('1,234'), 'Maksimal dua angka di belakang koma.');
    expect(validateQuantity('100000000'), 'Jumlahnya terlalu besar.');
    expect(validateQuantity('12,50'), isNull);
  });

  testWidgets('transport is selected first with km and today', (tester) async {
    await openSheet(tester);

    expect(find.text('Catat aktivitas'), findsOneWidget);
    expect(find.text('Jenis kendaraan'), findsOneWidget);
    expect(find.text('Mobil'), findsOneWidget);
    expect(find.text('Jarak tempuh'), findsOneWidget);
    expect(find.text('km'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Perkiraan juga boleh.'), findsOneWidget);
  });

  testWidgets('switching category changes the unit and clears the amount', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.enterText(quantityField(), '15');

    await tester.tap(find.text('Listrik'));
    await tester.pumpAndSettle();

    expect(find.text('Pemakaian listrik'), findsOneWidget);
    expect(find.text('kWh'), findsOneWidget);
    expect(find.text('Jenis kendaraan'), findsNothing);
    expect(find.text('15'), findsNothing);
  });

  testWidgets('meat offers both types and gram presets', (tester) async {
    await openSheet(tester, initialType: ActivityType.chicken);

    expect(find.text('Jenis daging'), findsOneWidget);
    expect(find.text('Ayam'), findsOneWidget);
    expect(find.text('Daging sapi'), findsOneWidget);
    expect(find.text('g'), findsOneWidget);

    await tester.tap(find.text('150 g'));
    await tester.pumpAndSettle();
    expect(find.text('150'), findsOneWidget);

    await tester.tap(find.text('Daging sapi'));
    await tester.pumpAndSettle();
    // Berganti jenis daging tidak menghapus berat yang sudah diisi.
    expect(find.text('150'), findsOneWidget);
  });

  testWidgets('invalid amounts show the message under the field', (
    tester,
  ) async {
    await openSheet(tester);

    await tester.enterText(quantityField(), '0');
    await tester.pumpAndSettle();

    expect(find.text('Jumlah harus lebih dari nol.'), findsOneWidget);
  });

  testWidgets('the close button dismisses the sheet', (tester) async {
    await openSheet(tester);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Catat aktivitas'), findsNothing);
  });

  testWidgets('the estimate appears after typing stops', (tester) async {
    await openSheet(tester);
    expect(find.text('Isi jumlah untuk melihat perkiraan.'), findsOneWidget);

    await tester.enterText(quantityField(), '1');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(quantityField(), '15');
    await tester.pump();
    expect(find.text('Menghitung…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/api/v1/tracker/estimate/');
    expect(jsonDecode(requests.single.body), containsPair('quantity', '15.00'));
    expect(find.text('3,2 kg CO₂e'), findsOneWidget);
    expect(find.text('Tinggi'), findsOneWidget);
  });

  testWidgets('changing the type asks for a new estimate', (tester) async {
    await openSheet(tester, initialType: ActivityType.chicken);
    reply = (request) => estimateOf(
      jsonDecode(request.body)['activity_type'] == 'beef' ? 6.8 : 0.9,
    );

    await tester.tap(find.text('150 g'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('0,9 kg CO₂e'), findsOneWidget);
    expect(find.text('Rendah'), findsOneWidget);

    await tester.tap(find.text('Daging sapi'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('6,8 kg CO₂e'), findsOneWidget);
    expect(find.text('Sangat tinggi'), findsOneWidget);
  });

  testWidgets('a server error is shown in the estimate box', (tester) async {
    reply = (_) => jsonResponse({
      '__all__': ['Gagal menghitung emisi. Coba lagi.'],
    }, 400);
    await openSheet(tester);

    await tester.enterText(quantityField(), '15');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Gagal menghitung emisi. Coba lagi.'), findsOneWidget);
  });

  testWidgets('invalid amounts never call the server', (tester) async {
    await openSheet(tester);

    await tester.enterText(quantityField(), '0');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(requests, isEmpty);
    expect(find.text('Isi jumlah untuk melihat perkiraan.'), findsOneWidget);
  });

  testWidgets('saving a new activity sends it and returns the result', (
    tester,
  ) async {
    reply = fakeServer;
    await openSheet(tester);

    await tester.enterText(quantityField(), '15');
    await tester.enterText(find.byType(TextFormField).last, ' Ke kampus ');
    await tester.tap(find.text('Simpan aktivitas'));
    await tester.pumpAndSettle();

    final save = requests.singleWhere(
      (r) => r.method == 'POST' && r.url.path == '/api/v1/tracker/activities/',
    );
    expect(jsonDecode(save.body), {
      'activity_type': 'car_travel',
      'quantity': '15.00',
      'date': formatApiDate(DateUtils.dateOnly(DateTime.now())),
      'description': 'Ke kampus',
    });
    expect(find.text('Catat aktivitas'), findsNothing);
    expect(sheetResult?.activity.id, 9);
    expect(sheetResult?.deleted, isFalse);
  });

  testWidgets('an empty form is not sent', (tester) async {
    reply = fakeServer;
    await openSheet(tester);

    await tester.tap(find.text('Simpan aktivitas'));
    await tester.pumpAndSettle();

    expect(find.text('Isi jumlahnya dulu.'), findsOneWidget);
    expect(requests, isEmpty);
    expect(find.text('Catat aktivitas'), findsOneWidget);
  });

  testWidgets('editing pre-fills the activity and saves with PUT', (
    tester,
  ) async {
    reply = fakeServer;
    await openSheet(
      tester,
      editing: Activity(
        id: 9,
        type: ActivityType.carTravel,
        quantity: 12.5,
        emissionKg: 2.3,
        date: DateTime(2026, 12, 1),
        description: 'Ke kampus',
      ),
    );

    expect(find.text('Ubah aktivitas'), findsOneWidget);
    expect(find.text('12,5'), findsOneWidget);
    expect(find.text('Ke kampus'), findsOneWidget);
    expect(find.text('1 Des 2026'), findsOneWidget);
    // Emisi tersimpan tampil tanpa meminta perkiraan baru.
    expect(find.text('2,3 kg CO₂e'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(quantityField(), '20');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    final save = requests.singleWhere((r) => r.method == 'PUT');
    expect(save.url.path, '/api/v1/tracker/activities/9/');
    expect(jsonDecode(save.body), containsPair('date', '2026-12-01'));
    expect(jsonDecode(save.body), containsPair('quantity', '20.00'));
    expect(sheetResult?.activity.quantity, 20);
  });

  testWidgets('a failed save keeps the sheet open with the message', (
    tester,
  ) async {
    reply = (request) => request.url.path == '/api/v1/tracker/estimate/'
        ? estimateOf(3.2)
        : jsonResponse({
            '__all__': ['Gagal menghitung emisi. Coba lagi.'],
          }, 400);
    await openSheet(tester);

    await tester.enterText(quantityField(), '15');
    await tester.tap(find.text('Simpan aktivitas'));
    await tester.pumpAndSettle();

    expect(find.text('Catat aktivitas'), findsOneWidget);
    expect(find.text('Gagal menghitung emisi. Coba lagi.'), findsOneWidget);
    expect(sheetResult, isNull);
  });

  testWidgets('only the edit sheet offers Hapus aktivitas', (tester) async {
    await openSheet(tester);
    expect(find.text('Hapus aktivitas'), findsNothing);
  });

  testWidgets('Hapus aktivitas confirms, then asks the caller to delete', (
    tester,
  ) async {
    reply = fakeServer;
    final activity = Activity(
      id: 9,
      type: ActivityType.electricity,
      quantity: 3.5,
      emissionKg: 2.4,
      date: DateTime(2026, 12, 7),
    );
    await openSheet(tester, editing: activity);

    final delete = find.text('Hapus aktivitas');
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Hapus aktivitas ini?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah aktivitas'), findsOneWidget);
    expect(sheetResult, isNull);

    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah aktivitas'), findsNothing);
    expect(sheetResult?.deleted, isTrue);
    expect(sheetResult?.activity.id, 9);
    // Sheet tidak menghapus sendiri; pemanggil yang mengirim DELETE.
    expect(requests.where((r) => r.method == 'DELETE'), isEmpty);
  });
}
