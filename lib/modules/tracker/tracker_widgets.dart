import 'package:flutter/material.dart';

import 'tracker_models.dart';
import 'tracker_style.dart';

/// Kartu kertas dengan garis tipis, dasar semua kartu Tracker.
class TrackerCard extends StatelessWidget {
  const TrackerCard({
    super.key,
    required this.child,
    this.color = trackerPaper,
    this.border = trackerLine,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(16),
    this.radius = const BorderRadius.all(Radius.circular(24)),
  });

  final Widget child;
  final Color color;
  final Color border;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: border, width: borderWidth),
      borderRadius: radius,
    ),
    child: child,
  );
}

/// Tombol utama hijau bergaris tinta dengan bayangan padat di bawahnya.
class TrackerPrimaryButton extends StatelessWidget {
  const TrackerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: enabled
            ? const [BoxShadow(color: trackerInk, offset: Offset(0, 4))]
            : null,
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? null : Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Figtree',
            fontWeight: FontWeight.w700,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: trackerGreen,
          foregroundColor: Colors.white,
          minimumSize: Size(expand ? double.infinity : 0, 49),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          side: BorderSide(color: enabled ? trackerInk : trackerLine, width: 2),
        ),
      ),
    );
  }
}

/// Lencana tingkat emisi: Rendah, Sedang, Tinggi, atau Sangat tinggi.
class EmissionBadge extends StatelessWidget {
  const EmissionBadge(this.level, {super.key});

  final EmissionLevel level;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Tingkat emisi ${level.label}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: level.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: level.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            level.label,
            style: TextStyle(
              fontFamily: 'Figtree',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: level.text,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Satu baris riwayat: ikon kategori, judul, tanggal, emisi, dan lencana.
class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.activity, this.onTap});

  final Activity activity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = activity.type.category;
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
