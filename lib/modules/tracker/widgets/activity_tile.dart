import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/emission_level.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import 'emission_badge.dart';

/// Satu baris aktivitas: ikon kategori, judul, tanggal, emisi, dan lencana.
///
/// ```
/// [ikon]  Naik mobil 15 km           2,8 kg
///         7 Des · ke kampus        [Sedang]
/// ```
class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.activity, this.onTap});

  final Activity activity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = activity.type.category;
    // Catatan pengguna diutamakan; tanpa catatan, tampilkan kategorinya.
    final note = activity.description.trim();
    final subtitle =
        '${formatShortDate(activity.date)} · '
        '${note.isEmpty ? category.label : note}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: category.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(category.icon, size: 20, color: trackerInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.type.describe(activity.quantity),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: trackerInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 12,
                      color: trackerMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${formatKg(activity.emissionKg)} kg',
                  style: trackerHeading(16),
                ),
                const SizedBox(height: 4),
                EmissionBadge(EmissionLevel.of(activity.emissionKg)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
