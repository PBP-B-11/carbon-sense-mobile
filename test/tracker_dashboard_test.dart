import 'package:carbon_sense_mobile/modules/tracker/tracker_dashboard.dart';
import 'package:carbon_sense_mobile/modules/tracker/tracker_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TrackerDashboard dashboard({
  double today = 5.8,
  double week = 42.6,
  double month = 168.3,
  double average = 7.1,
  CategoryEmission? top,
}) => TrackerDashboard(
  period: TrackerPeriod.month,
  periodLabel: 'Bulan ini',
  periodEmissions: month,
  todayEmissions: today,
  weekEmissions: week,
  averageDailyEmissions: average,
  totalEmissions: month,
  categories: const [],
  topCategory: top,
  chart: const [],
);

const transport = CategoryEmission(
  label: 'Transportasi',
  icon: Icons.directions_car_outlined,
  emissions: 80.8,
  percentage: 48.0,
);

Future<void> pumpGrid(
  WidgetTester tester,
  TrackerDashboard data, {
  double width = 390,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: TrackerStatGrid(dashboard: data),
        ),
      ),
    ),
  );
}

String allText(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((text) => text.text.toPlainText())
    .join(' | ');

void main() {
  testWidgets('shows the four cards from the design', (tester) async {
    await pumpGrid(tester, dashboard(top: transport));
    final text = allText(tester);

    expect(text, contains('5,8 kg CO₂e'));
    expect(text, contains('42,6 kg CO₂e'));
    expect(text, contains('168,3 kg CO₂e'));
    expect(text, contains('48% transportasi'));
    expect(find.text('Di bawah rata-rata harian'), findsOneWidget);
    expect(find.text('Rata-rata 7 hari 7,1 kg/hari'), findsOneWidget);
    expect(find.text('Sejak tanggal 1'), findsOneWidget);
    expect(find.text('Dari total bulan ini'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Sumber terbesar Transportasi, 48 persen dari total bulan ini.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('compares today with the daily average', (tester) async {
    await pumpGrid(tester, dashboard(today: 9, average: 7.1));
    expect(find.text('Di atas rata-rata harian'), findsOneWidget);

    await pumpGrid(tester, dashboard(today: 0, average: 7.1));
    expect(find.text('Belum ada aktivitas hari ini'), findsOneWidget);
  });

  testWidgets('meat is shown as Makanan and empty months say so', (
    tester,
  ) async {
    await pumpGrid(
      tester,
      dashboard(
        top: const CategoryEmission(
          label: 'Daging',
          icon: Icons.restaurant_outlined,
          emissions: 4,
          percentage: 73.16,
        ),
      ),
    );
    expect(allText(tester), contains('73% makanan'));

    await pumpGrid(tester, dashboard(today: 0, week: 0, month: 0));
    expect(find.text('Belum ada'), findsOneWidget);
    expect(find.text('Catat aktivitas untuk melihatnya'), findsOneWidget);
  });

  testWidgets('cards fit on a narrow phone', (tester) async {
    await pumpGrid(
      tester,
      dashboard(today: 1234.5, week: 2345.6, month: 9876.5, top: transport),
      width: 320,
    );

    expect(tester.takeException(), isNull);
  });
}
