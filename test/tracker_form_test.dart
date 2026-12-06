import 'package:carbon_sense_mobile/modules/tracker/tracker_form.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openSheet(
  WidgetTester tester, {
  ActivityType initialType = ActivityType.carTravel,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showActivitySheet(context, initialType: initialType),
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
}
