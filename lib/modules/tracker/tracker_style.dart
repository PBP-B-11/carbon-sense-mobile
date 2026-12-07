import 'package:flutter/material.dart';

import 'tracker_models.dart';

// Warna mengikuti design system Carbon Sense (sama dengan modul Profil).
const trackerInk = Color(0xFF14301F);
const trackerPaper = Color(0xFFFFFAF0);
const trackerCream = Color(0xFFF1E9D8);
const trackerMuted = Color(0xFF55604F);
const trackerLine = Color(0xFFDCCFB4);
const trackerGreen = Color(0xFF2C7A4B);
const trackerLime = Color(0xFFD3E86A);
const trackerWidth = 480.0;

TextStyle trackerHeading(double size, {Color color = trackerInk}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  fontWeight: FontWeight.w800,
  fontVariations: const [FontVariation('wght', 800)],
  height: 1.07,
  color: color,
);

/// Label kecil bergaya miring, misalnya "Hari ini" di atas angka kartu.
TextStyle trackerEyebrow({Color color = trackerGreen}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: 14,
  fontStyle: FontStyle.italic,
  color: color,
);

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Angka gaya Indonesia: koma untuk desimal, titik untuk ribuan.
String formatDecimal(double value, {int digits = 1, bool trimZeros = false}) {
  final parts = value.abs().toStringAsFixed(digits).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  var fraction = parts.length > 1 ? parts[1] : '';
  if (trimZeros) fraction = fraction.replaceFirst(RegExp(r'0+$'), '');
  final sign = value < 0 && double.parse(parts.join('.')) != 0 ? '-' : '';
  return fraction.isEmpty ? '$sign$whole' : '$sign$whole,$fraction';
}

/// Emisi dalam kg dengan satu desimal; nilai sangat kecil memakai dua desimal.
String formatKg(double kg) =>
    formatDecimal(kg, digits: kg > 0 && kg < 0.1 ? 2 : 1);

/// Kuantitas input tanpa nol berlebih, misalnya 15 atau 12,5.
String formatQuantity(double quantity) =>
    formatDecimal(quantity, digits: 2, trimZeros: true);

/// Tanggal pendek seperti "30 Sep".
String formatShortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]}';

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Judul kelompok riwayat: "Hari ini · 7 Des", "Kemarin · 6 Des",
/// atau "Sabtu · 5 Des". Tahun ditambahkan bila berbeda dari [today].
String formatDayHeading(DateTime date, DateTime today) {
  final day = DateUtils.dateOnly(date);
  final now = DateUtils.dateOnly(today);
  final name = switch (now.difference(day).inDays) {
    0 => 'Hari ini',
    1 => 'Kemarin',
    _ => _weekdays[day.weekday - 1],
  };
  final year = day.year == now.year ? '' : ' ${day.year}';
  return '$name · ${formatShortDate(day)}$year';
}

/// Kategori tampilan. Ayam dan sapi sama-sama masuk Makanan.
enum ActivityCategory {
  transport('Transportasi', Icons.directions_car_outlined, Color(0xFFDCEBF2)),
  electricity('Listrik', Icons.bolt_outlined, Color(0xFFFBEFC9)),
  food('Makanan', Icons.restaurant, Color(0xFFE1EEDC));

  const ActivityCategory(this.label, this.icon, this.tint);

  final String label;
  final IconData icon;

  /// Latar ikon pada baris aktivitas.
  final Color tint;
}

/// Server menamai kategori ayam dan sapi "Daging"; aplikasi memakai "Makanan".
String displayCategoryLabel(String serverLabel) =>
    serverLabel == 'Daging' ? ActivityCategory.food.label : serverLabel;

extension ActivityTypeDisplay on ActivityType {
  ActivityCategory get category => switch (this) {
    ActivityType.carTravel => ActivityCategory.transport,
    ActivityType.electricity => ActivityCategory.electricity,
    ActivityType.chicken || ActivityType.beef => ActivityCategory.food,
  };

  /// Judul baris aktivitas, misalnya "Naik mobil 15 km".
  String describe(double quantity) {
    final amount = '${formatQuantity(quantity)} $unit';
    return switch (this) {
      ActivityType.carTravel => 'Naik mobil $amount',
      ActivityType.electricity => 'Listrik $amount',
      ActivityType.chicken => 'Daging ayam $amount',
      ActivityType.beef => 'Daging sapi $amount',
    };
  }
}

/// Tingkat emisi satu aktivitas. Ambang dihitung di aplikasi (kg CO₂e).
enum EmissionLevel {
  low('Rendah', Color(0xFF2C7A4B), Color(0xFFDDEFD9), Color(0xFF1F5E37)),
  medium('Sedang', Color(0xFFE0A21A), Color(0xFFFBEBC2), Color(0xFF6E5207)),
  high('Tinggi', Color(0xFFC8372D), Color(0xFFF6D6D1), Color(0xFF8F2620)),
  veryHigh(
    'Sangat tinggi',
    Color(0xFFC8372D),
    Color(0xFFF2C2BC),
    Color(0xFF8F2620),
  );

  const EmissionLevel(this.label, this.dot, this.background, this.text);

  final String label;
  final Color dot;
  final Color background;
  final Color text;

  static EmissionLevel of(double kg) => switch (kg) {
    < 1 => low,
    < 3 => medium,
    < 5 => high,
    _ => veryHigh,
  };
}
