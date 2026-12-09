import 'package:flutter/material.dart';

// Mengubah angka dan tanggal menjadi teks gaya Indonesia.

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

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Angka gaya Indonesia: koma untuk desimal, titik untuk ribuan.
///
/// `formatDecimal(1234.5)` menjadi "1.234,5".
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

/// Tanggal dalam format `YYYY-MM-DD` yang diterima API.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
