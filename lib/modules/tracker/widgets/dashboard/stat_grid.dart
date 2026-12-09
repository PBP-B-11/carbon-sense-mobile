import 'package:flutter/material.dart';

import '../../models/dashboard.dart';
import '../../utils/format.dart';
import '../../utils/theme.dart';
import '../tracker_card.dart';

/// Empat kartu ringkasan dalam dua baris:
///
/// ```
/// [ Hari ini  ] [ Minggu ini      ]
/// [ Bulan ini ] [ Sumber terbesar ]
/// ```
class TrackerStatGrid extends StatelessWidget {
  const TrackerStatGrid({super.key, required this.dashboard});

  final TrackerDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final today = dashboard.todayEmissions;
    final average = dashboard.averageDailyEmissions;

    // Kartu "Hari ini" membandingkan emisi hari ini dengan rata-rata harian.
    final (todayNote, todayColor) = switch (today) {
      0 => ('Belum ada aktivitas hari ini', trackerMuted),
      _ when today < average => ('Di bawah rata-rata harian', trackerGreen),
      _ when today > average => ('Di atas rata-rata harian', trackerDanger),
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

  /// Dua kartu berdampingan yang dibuat sama tinggi.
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

/// Kartu angka emisi: label miring, angka besar, dan catatan kecil.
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

/// Kartu gelap "Sumber terbesar", misalnya "62% transportasi".
class _TopSourceCard extends StatelessWidget {
  const _TopSourceCard({required this.category});

  /// `null` jika bulan ini belum ada emisi.
  final CategoryEmission? category;

  @override
  Widget build(BuildContext context) {
    final name = category?.displayLabel;
    final percent = category?.percentage.round();

    return Semantics(
      container: true,
      label: name == null
          ? 'Sumber terbesar belum ada. Catat aktivitas untuk melihatnya.'
          : 'Sumber terbesar $name, $percent persen dari total bulan ini.',
      excludeSemantics: true,
      child: TrackerCard(
        color: trackerForest,
        border: trackerForest,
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
