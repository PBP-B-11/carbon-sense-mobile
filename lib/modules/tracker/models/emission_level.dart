import 'package:flutter/material.dart';

/// Tingkat emisi satu aktivitas. Ambangnya dihitung di aplikasi (kg CO₂e).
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

  /// Di bawah 1 kg Rendah, di bawah 3 kg Sedang, di bawah 5 kg Tinggi,
  /// selebihnya Sangat tinggi.
  static EmissionLevel of(double kg) => switch (kg) {
    < 1 => low,
    < 3 => medium,
    < 5 => high,
    _ => veryHigh,
  };
}
