import 'package:flutter/material.dart';

/// Jenis aktivitas yang dihitung server, sama dengan pilihan di situs web.
enum ActivityType {
  carTravel('car_travel', 'Mobil', 'km', Icons.directions_car_outlined),
  electricity('electricity', 'Listrik', 'kWh', Icons.bolt_outlined),
  // Berat daging adalah perkiraan berat mentah, bukan berat seluruh hidangan.
  chicken('chicken', 'Ayam', 'g', Icons.restaurant_outlined),
  beef('beef', 'Daging sapi', 'g', Icons.lunch_dining_outlined);

  const ActivityType(this.value, this.label, this.unit, this.icon);

  final String value;
  final String label;
  final String unit;
  final IconData icon;

  bool get isMeat => this == chicken || this == beef;

  static ActivityType fromValue(String value) => values.firstWhere(
    (type) => type.value == value,
    orElse: () =>
        throw FormatException('Jenis aktivitas tidak dikenal: $value'),
  );
}

/// Periode ringkasan dashboard.
enum TrackerPeriod {
  week('week', 'Minggu ini'),
  month('month', 'Bulan ini'),
  year('year', 'Tahun ini');

  const TrackerPeriod(this.value, this.label);

  final String value;
  final String label;

  static TrackerPeriod fromValue(String value) =>
      values.firstWhere((period) => period.value == value, orElse: () => week);
}