import 'package:flutter/material.dart';

import '../../models/activity_type.dart';
import '../../models/dashboard.dart';
import '../../utils/format.dart';
import '../../utils/theme.dart';
import '../tracker_card.dart';

/// Rincian emisi bulan ini per kategori, diurutkan dari yang terbesar,
/// ditutup dengan saran untuk kategori terbesar.
class TrackerCategoryBreakdown extends StatelessWidget {
  const TrackerCategoryBreakdown({super.key, required this.dashboard});

  final TrackerDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final categories = [...dashboard.categories]
      ..sort((a, b) => b.emissions.compareTo(a.emissions));
    final tip = _tipFor(dashboard.topCategory);

    return TrackerCard(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      radius: const BorderRadius.only(
        topLeft: Radius.circular(28),
        topRight: Radius.circular(36),
        bottomRight: Radius.circular(36),
        bottomLeft: Radius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(),
          for (final category in categories) ...[
            const SizedBox(height: 14),
            _CategoryRow(category: category),
          ],
          if (tip != null) ...[const SizedBox(height: 18), _TipBox(text: tip)],
        ],
      ),
    );
  }

  /// "Rincian per kategori" dengan pil periode di kanan.
  Widget _title() => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text('Rincian per kategori', style: trackerHeading(20)),
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: trackerSand,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          dashboard.periodLabel,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );

  /// Saran sederhana untuk kategori terbesar, dihitung di aplikasi.
  static String? _tipFor(CategoryEmission? top) {
    if (top == null) return null;
    final share =
        '${top.displayLabel} menyumbang '
        '${top.percentage.round()}% emisimu bulan ini.';
    return switch (top.category) {
      ActivityCategory.transport =>
        '$share Coba ganti satu perjalanan mobil dengan KRL, bus, atau '
            'sepeda.',
      ActivityCategory.electricity =>
        '$share Matikan AC dan peralatan yang tidak dipakai, terutama di '
            'malam hari.',
      ActivityCategory.food =>
        '$share Ganti satu porsi daging sapi dengan ayam atau sayur; '
            'emisinya jauh lebih rendah.',
      null => null,
    };
  }
}

/// Satu kategori: ikon, nama, total kg, dan batang persentase.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category});

  final CategoryEmission category;

  // Warna batang mengikuti situs web: transportasi paling gelap.
  static const _barColors = {
    ActivityCategory.transport: trackerGreen,
    ActivityCategory.electricity: Color(0xFF5E9A6C),
    ActivityCategory.food: Color(0xFF8DBA94),
  };

  @override
  Widget build(BuildContext context) {
    final kind = category.category;
    final label = category.displayLabel;
    final share = (category.percentage / 100).clamp(0.0, 1.0);

    return Semantics(
      container: true,
      label:
          '$label ${formatKg(category.emissions)} kilogram, '
          '${category.percentage.round()} persen dari total',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(kind?.icon ?? category.icon, size: 18, color: trackerInk),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${formatKg(category.emissions)} kg',
                style: trackerHeading(16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 10,
              backgroundColor: trackerSand,
              color: _barColors[kind] ?? trackerGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipBox extends StatelessWidget {
  const _TipBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFE6F2E1),
      border: Border.all(color: const Color(0xFF6FAF7F), width: 1.5),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lightbulb_outline, size: 18, color: trackerGreen),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 13, height: 1.45)),
        ),
      ],
    ),
  );
}
