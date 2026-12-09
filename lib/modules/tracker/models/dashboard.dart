import 'package:flutter/material.dart';

import '../utils/parse.dart';
import 'activity_type.dart';

/// Periode ringkasan dashboard.
enum TrackerPeriod {
  week('week', 'Minggu ini'),
  month('month', 'Bulan ini'),
  year('year', 'Tahun ini');

  const TrackerPeriod(this.value, this.label);

  /// Nilai `?period=` di API.
  final String value;
  final String label;

  static TrackerPeriod fromValue(String value) =>
      values.firstWhere((period) => period.value == value, orElse: () => week);
}

/// Ringkasan dari `tracker/dashboard/`. Semua emisi dalam kg CO₂e.
class TrackerDashboard {
  const TrackerDashboard({
    required this.period,
    required this.periodLabel,
    required this.periodEmissions,
    required this.todayEmissions,
    required this.weekEmissions,
    required this.averageDailyEmissions,
    required this.totalEmissions,
    required this.categories,
    required this.topCategory,
    required this.chart,
  });

  factory TrackerDashboard.fromJson(Map<String, dynamic> json) =>
      TrackerDashboard(
        period: TrackerPeriod.fromValue(json['period'] as String),
        periodLabel: json['period_label'] as String,
        periodEmissions: parseJsonNumber(json['period_emissions']),
        todayEmissions: parseJsonNumber(json['today_emissions']),
        weekEmissions: parseJsonNumber(json['week_emissions']),
        averageDailyEmissions: parseJsonNumber(json['average_daily_emissions']),
        totalEmissions: parseJsonNumber(json['total_emissions']),
        categories: [
          for (final item in json['category_breakdown'] as List)
            CategoryEmission.fromJson(item as Map<String, dynamic>),
        ],
        topCategory: switch (json['top_category']) {
          final Map<String, dynamic> top => CategoryEmission.fromJson(top),
          _ => null,
        },
        chart: [
          for (final item in json['daily_chart'] as List)
            ChartBar.fromJson(item as Map<String, dynamic>),
        ],
      );

  final TrackerPeriod period;
  final String periodLabel;
  final double periodEmissions;
  final double todayEmissions;
  final double weekEmissions;

  /// Rata-rata 7 hari terakhir, termasuk hari tanpa aktivitas.
  final double averageDailyEmissions;
  final double totalEmissions;
  final List<CategoryEmission> categories;

  /// Sumber emisi terbesar pada periode ini, `null` jika belum ada emisi.
  final CategoryEmission? topCategory;
  final List<ChartBar> chart;
}

/// Emisi satu kategori dashboard. Ayam dan sapi digabung oleh server.
class CategoryEmission {
  const CategoryEmission({
    required this.label,
    required this.icon,
    required this.emissions,
    required this.percentage,
  });

  factory CategoryEmission.fromJson(Map<String, dynamic> json) =>
      CategoryEmission(
        label: json['label'] as String,
        icon: switch (json['icon']) {
          'i-car' => Icons.directions_car_outlined,
          'i-zap' => Icons.bolt_outlined,
          'i-utensils' => Icons.restaurant_outlined,
          _ => Icons.eco_outlined,
        },
        emissions: parseJsonNumber(json['emissions']),
        percentage: parseJsonNumber(json['percentage']),
      );

  /// Label dari server, misalnya "Daging".
  final String label;
  final IconData icon;
  final double emissions;
  final double percentage;

  /// Kategori aplikasi, atau `null` bila server mengirim kategori baru.
  ActivityCategory? get category => ActivityCategory.fromServerLabel(label);

  /// Label untuk pengguna: "Daging" ditampilkan sebagai "Makanan".
  String get displayLabel => category?.label ?? label;
}

/// Satu batang grafik: hari (minggu, bulan) atau bulan (tahun).
class ChartBar {
  const ChartBar({
    required this.label,
    required this.date,
    required this.emissions,
    required this.isFuture,
  });

  factory ChartBar.fromJson(Map<String, dynamic> json) => ChartBar(
    label: json['label'] as String,
    date: parseJsonDate(json['date']),
    emissions: parseJsonNumber(json['emissions']),
    isFuture: json['is_future'] as bool,
  );

  final String label;
  final DateTime date;
  final double emissions;
  final bool isFuture;
}
