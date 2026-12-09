import 'package:flutter/material.dart';

import '../utils/format.dart';
import '../utils/theme.dart';

/// Jenis aktivitas yang dihitung server, sama dengan pilihan di situs web.
enum ActivityType {
  carTravel('car_travel', 'Mobil', 'km', Icons.directions_car_outlined),
  electricity('electricity', 'Listrik', 'kWh', Icons.bolt_outlined),
  // Berat daging adalah perkiraan berat mentah, bukan berat seluruh hidangan.
  chicken('chicken', 'Ayam', 'g', Icons.restaurant_outlined),
  beef('beef', 'Daging sapi', 'g', Icons.lunch_dining_outlined);

  const ActivityType(this.value, this.label, this.unit, this.icon);

  /// Nilai `activity_type` di API.
  final String value;
  final String label;
  final String unit;
  final IconData icon;

  bool get isMeat => this == chicken || this == beef;

  ActivityCategory get category => switch (this) {
    carTravel => ActivityCategory.transport,
    electricity => ActivityCategory.electricity,
    chicken || beef => ActivityCategory.food,
  };

  /// Judul baris aktivitas, misalnya "Naik mobil 15 km".
  String describe(double quantity) {
    final amount = '${formatQuantity(quantity)} $unit';
    return switch (this) {
      carTravel => 'Naik mobil $amount',
      electricity => 'Listrik $amount',
      chicken => 'Daging ayam $amount',
      beef => 'Daging sapi $amount',
    };
  }

  static ActivityType fromValue(String value) => values.firstWhere(
    (type) => type.value == value,
    orElse: () =>
        throw FormatException('Jenis aktivitas tidak dikenal: $value'),
  );
}

/// Kategori yang dilihat pengguna. Ayam dan sapi sama-sama masuk Makanan.
enum ActivityCategory {
  transport('Transportasi', Icons.directions_car_outlined, Color(0xFFDCEBF2)),
  electricity('Listrik', Icons.bolt_outlined, Color(0xFFFBEFC9)),
  food('Makanan', Icons.restaurant, trackerMint);

  const ActivityCategory(this.label, this.icon, this.tint);

  final String label;
  final IconData icon;

  /// Latar ikon pada baris aktivitas.
  final Color tint;

  /// Jenis aktivitas dalam kategori ini, misalnya Ayam dan Daging sapi.
  List<ActivityType> get types =>
      ActivityType.values.where((type) => type.category == this).toList();

  /// Kategori dari label dashboard server. Server menamai kategori makanan
  /// "Daging"; aplikasi memakai "Makanan".
  static ActivityCategory? fromServerLabel(String label) => switch (label) {
    'Transportasi' => transport,
    'Listrik' => electricity,
    'Daging' || 'Makanan' => food,
    _ => null,
  };
}
