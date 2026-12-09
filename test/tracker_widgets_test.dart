import 'package:carbon_sense_mobile/modules/tracker/models/activity.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/activity_type.dart';
import 'package:carbon_sense_mobile/modules/tracker/models/emission_level.dart';
import 'package:carbon_sense_mobile/modules/tracker/utils/format.dart';
import 'package:carbon_sense_mobile/modules/tracker/widgets/activity_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numbers use Indonesian separators', () {
    expect(formatKg(5.8), '5,8');
    expect(formatKg(168.34), '168,3');
    expect(formatKg(1234.56), '1.234,6');
    expect(formatKg(0), '0,0');
    expect(formatKg(0.04), '0,04');
    expect(formatQuantity(15), '15');
    expect(formatQuantity(12.5), '12,5');
    expect(formatQuantity(0.25), '0,25');
    expect(formatShortDate(DateTime(2026, 9, 30)), '30 Sep');
    expect(formatShortDate(DateTime(2026, 5, 2)), '2 Mei');
  });

  test('emission levels match the design examples', () {
    expect(EmissionLevel.of(0.7), EmissionLevel.low);
    expect(EmissionLevel.of(0.99), EmissionLevel.low);
    expect(EmissionLevel.of(1), EmissionLevel.medium);
    expect(EmissionLevel.of(1.9), EmissionLevel.medium);
    expect(EmissionLevel.of(3.2), EmissionLevel.high);
    expect(EmissionLevel.of(5), EmissionLevel.veryHigh);
    expect(EmissionLevel.of(6.8), EmissionLevel.veryHigh);
  });

  test('activity types map to display categories and titles', () {
    expect(ActivityType.carTravel.describe(15), 'Naik mobil 15 km');
    expect(ActivityType.electricity.describe(4.5), 'Listrik 4,5 kWh');
    expect(ActivityType.chicken.describe(150), 'Daging ayam 150 g');
    expect(ActivityType.beef.category, ActivityCategory.food);
    expect(ActivityType.carTravel.category.label, 'Transportasi');
  });

  testWidgets('activity tile shows title, date, emission and level', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityTile(
            activity: Activity(
              id: 1,
              type: ActivityType.carTravel,
              quantity: 15,
              emissionKg: 3.2,
              date: DateTime(2026, 9, 30),
            ),
            onTap: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Naik mobil 15 km'), findsOneWidget);
    expect(find.text('30 Sep · Transportasi'), findsOneWidget);
    expect(find.text('3,2 kg'), findsOneWidget);
    expect(find.text('Tinggi'), findsOneWidget);
    // Baris yang dapat diketuk menggabungkan label lencana ke label barisnya.
    expect(
      find.bySemanticsLabel(RegExp(r'3,2 kg\s+Tingkat emisi Tinggi')),
      findsOneWidget,
    );

    await tester.tap(find.byType(ActivityTile));
    expect(taps, 1);
  });

  testWidgets('a description replaces the category in the subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityTile(
            activity: Activity(
              id: 2,
              type: ActivityType.beef,
              quantity: 200,
              emissionKg: 6.8,
              date: DateTime(2026, 9, 29),
              description: 'Makan steak',
            ),
          ),
        ),
      ),
    );

    expect(find.text('29 Sep · Makan steak'), findsOneWidget);
    expect(find.text('Sangat tinggi'), findsOneWidget);
  });
}
