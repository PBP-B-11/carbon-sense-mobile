import 'package:flutter/material.dart';

import 'tracker_models.dart';
import 'tracker_style.dart';
import 'tracker_widgets.dart';

const _forest = Color(0xFF1A3F2A);
const _danger = Color(0xFFA9231D);

/// Empat kartu ringkasan: hari ini, minggu ini, bulan ini, dan sumber terbesar.
class TrackerStatGrid extends StatelessWidget {
  const TrackerStatGrid({super.key, required this.dashboard});

  final TrackerDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final today = dashboard.todayEmissions;
    final average = dashboard.averageDailyEmissions;
    final (todayNote, todayColor) = switch (today) {
      0 => ('Belum ada aktivitas hari ini', trackerMuted),
      _ when today < average => ('Di bawah rata-rata harian', trackerGreen),
      _ when today > average => ('Di atas rata-rata harian', _danger),
      _ => ('Sama dengan rata-rata harian', trackerGreen),
    };

    return Column(
      children: [
        _row(
          _StatCard(
            label: 'Hari ini',
            value: today,
            note: todayNote,
            noteColor: todayColor,
            radius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(30),
              bottomRight: Radius.circular(24),
              bottomLeft: Radius.circular(28),
            ),
          ),
          _StatCard(
            label: 'Minggu ini',
            value: dashboard.weekEmissions,
            note: 'Rata-rata 7 hari ${formatKg(average)} kg/hari',
            border: trackerInk,
            borderWidth: 2,
            radius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(30),
              bottomRight: Radius.circular(30),
              bottomLeft: Radius.circular(22),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _row(
          _StatCard(
            label: 'Bulan ini',
            value: dashboard.periodEmissions,
            note: 'Sejak tanggal 1',
            radius: const BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(22),
              bottomRight: Radius.circular(24),
              bottomLeft: Radius.circular(24),
            ),
          ),
          _TopSourceCard(category: dashboard.topCategory),
        ),
      ],
    );
  }

  // Kedua kartu dalam satu baris dibuat sama tinggi.
  Widget _row(Widget left, Widget right) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.note,
    required this.radius,
    this.noteColor = trackerGreen,
    this.border = trackerLine,
    this.borderWidth = 1,
  });

  final String label;
  final double value;
  final String note;
  final Color noteColor;
  final Color border;
  final double borderWidth;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label ${formatKg(value)} kilogram CO2e. $note',
    excludeSemantics: true,
    child: TrackerCard(
      border: border,
      borderWidth: borderWidth,
      radius: radius,
      padding: const EdgeInsets.fromLTRB(14, 16, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: trackerEyebrow()),
          const SizedBox(height: 6),
          _Amount(value: formatKg(value)),
          const SizedBox(height: 6),
          Text(
            note,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: noteColor,
            ),
          ),
        ],
      ),
    ),
  );
}

class _TopSourceCard extends StatelessWidget {
  const _TopSourceCard({required this.category});

  final CategoryEmission? category;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    final name = category == null ? null : displayCategoryLabel(category.label);
    final percent = category?.percentage.round();

    return Semantics(
      container: true,
      label: name == null
          ? 'Sumber terbesar belum ada. Catat aktivitas untuk melihatnya.'
          : 'Sumber terbesar $name, $percent persen dari total bulan ini.',
      excludeSemantics: true,
      child: TrackerCard(
        color: _forest,
        border: _forest,
        padding: const EdgeInsets.fromLTRB(14, 16, 12, 14),
        radius: const BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
          bottomRight: Radius.circular(34),
          bottomLeft: Radius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sumber terbesar',
              style: trackerEyebrow(color: const Color(0xFFE3EFD3)),
            ),
            const SizedBox(height: 6),
            if (name == null)
              Text('Belum ada', style: trackerHeading(22, color: trackerLime))
            else
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$percent%',
                      style: trackerHeading(30, color: trackerLime),
                    ),
                    TextSpan(
                      text: ' ${name.toLowerCase()}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: trackerPaper,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              name == null
                  ? 'Catat aktivitas untuk melihatnya'
                  : 'Dari total bulan ini',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: trackerPaper,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rincian emisi bulan ini per kategori, diurutkan dari yang terbesar.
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
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Rincian per kategori',
                    style: trackerHeading(20),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6DCC6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  dashboard.periodLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          for (final category in categories) ...[
            const SizedBox(height: 14),
            _CategoryRow(category: category),
          ],
          if (tip != null) ...[const SizedBox(height: 18), _TipBox(text: tip)],
        ],
      ),
    );
  }

  // Saran sederhana untuk kategori terbesar, dihitung di aplikasi.
  static String? _tipFor(CategoryEmission? top) {
    if (top == null) return null;
    final share =
        '${displayCategoryLabel(top.label)} menyumbang '
        '${top.percentage.round()}% emisimu bulan ini.';
    return switch (_categoryOf(top.label)) {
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

ActivityCategory? _categoryOf(String serverLabel) {
  final label = displayCategoryLabel(serverLabel);
  for (final category in ActivityCategory.values) {
    if (category.label == label) return category;
  }
  return null;
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category});

  final CategoryEmission category;

  // Warna batang mengikuti situs web: transportasi paling gelap.
  static const _fills = {
    ActivityCategory.transport: trackerGreen,
    ActivityCategory.electricity: Color(0xFF5E9A6C),
    ActivityCategory.food: Color(0xFF8DBA94),
  };

  @override
  Widget build(BuildContext context) {
    final kind = _categoryOf(category.label);
    final label = displayCategoryLabel(category.label);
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
              backgroundColor: const Color(0xFFE6DCC6),
              color: _fills[kind] ?? trackerGreen,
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

/// Angka besar dengan satuan kecil di sebelahnya, misalnya "5,8 kg CO₂e".
class _Amount extends StatelessWidget {
  const _Amount({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: value, style: trackerHeading(30)),
        const TextSpan(
          text: ' kg CO₂e',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: trackerInk,
          ),
        ),
      ],
    ),
  );
}
