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


// Dashboard mengirim angka JSON, sedangkan aktivitas mengirim string desimal.
double _number(Object? value) => switch (value) {
  final num number => number.toDouble(),
  final String text => double.parse(text),
  _ => throw const FormatException('Angka tidak valid.'),
};

DateTime _date(Object? value) => DateTime.parse(value as String);

/// Format tanggal `YYYY-MM-DD` yang diterima API.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Data form aktivitas sebelum disimpan, dipakai untuk estimasi, tambah, dan edit.
class ActivityInput {
  const ActivityInput({
    required this.type,
    required this.quantity,
    required this.date,
    this.description = '',
  });

  final ActivityType type;
  final double quantity;
  final DateTime date;
  final String description;

  Map<String, Object> toJson() => {
    'activity_type': type.value,
    // Server menyimpan kuantitas dengan dua angka desimal.
    'quantity': quantity.toStringAsFixed(2),
    'date': formatApiDate(date),
    'description': description.trim(),
  };
}

/// Aktivitas tersimpan milik pengguna.
class Activity {
  const Activity({
    required this.id,
    required this.type,
    required this.quantity,
    required this.emissionKg,
    required this.date,
    this.description = '',
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    id: json['id'] as int,
    type: ActivityType.fromValue(json['activity_type'] as String),
    description: json['description'] as String? ?? '',
    quantity: _number(json['quantity']),
    emissionKg: _number(json['emission_kg']),
    date: _date(json['date']),
  );

  final int id;
  final ActivityType type;
  final double quantity;
  final double emissionKg;
  final DateTime date;
  final String description;

  ActivityInput toInput() => ActivityInput(
    type: type,
    quantity: quantity,
    date: date,
    description: description,
  );
}

/// Satu halaman riwayat aktivitas (`?page=`).
class ActivityPage {
  const ActivityPage({
    required this.count,
    required this.hasMore,
    required this.results,
  });

  factory ActivityPage.fromJson(Map<String, dynamic> json) => ActivityPage(
    count: json['count'] as int,
    hasMore: json['next'] != null,
    results: [
      for (final item in json['results'] as List)
        Activity.fromJson(item as Map<String, dynamic>),
    ],
  );

  final int count;
  final bool hasMore;
  final List<Activity> results;
}