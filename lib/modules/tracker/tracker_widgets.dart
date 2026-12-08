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

/// Chip pilihan. Kategori terpilih berwarna tinta; opsi terpilih berwarna lime.
class TrackerChip extends StatelessWidget {
  const TrackerChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.strong = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  /// `true` untuk chip kategori (tinta), `false` untuk chip opsi (lime).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final background = !selected
        ? trackerPaper
        : strong
        ? trackerInk
        : trackerLime;
    final foreground = selected && strong ? trackerPaper : trackerInk;
    const shape = StadiumBorder(
      side: BorderSide(color: trackerInk, width: 1.5),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: selected && !strong
              ? const [BoxShadow(color: trackerInk, offset: Offset(0, 3))]
              : null,
        ),
        child: Material(
          color: background,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 17, color: foreground),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Snackbar hijau tua dengan ikon centang dan tombol "Urungkan" opsional.
SnackBar trackerSnackBar({
  required String title,
  String? detail,
  VoidCallback? onUndo,
}) => SnackBar(
  behavior: SnackBarBehavior.floating,
  backgroundColor: const Color(0xFF1A3F2A),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  // Tetap hilang sendiri walau ada tombol Urungkan.
  persist: false,
  duration: const Duration(seconds: 5),
  content: Row(
    children: [
      const CircleAvatar(
        radius: 11,
        backgroundColor: trackerLime,
        foregroundColor: trackerInk,
        child: Icon(Icons.check, size: 15),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Figtree',
                fontWeight: FontWeight.w700,
                color: trackerPaper,
              ),
            ),
            if (detail != null)
              Text(
                detail,
                style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 12,
                  color: Color(0xFFD9E5D2),
                ),
              ),
          ],
        ),
      ),
    ],
  ),
  action: onUndo == null
      ? null
      : SnackBarAction(
          label: 'Urungkan',
          textColor: trackerLime,
          onPressed: onUndo,
        ),
);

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

/// Menanyakan "Hapus aktivitas ini?". Mengembalikan `true` jika pengguna
/// memilih Hapus.
Future<bool> confirmDeleteActivity(
  BuildContext context,
  Activity activity,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(activity: activity),
    ) ??
    false;

/// Dialog "Hapus aktivitas ini?" dengan tombol Batal dan Hapus.
class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    const danger = Color(0xFFA9231D);
    final title = activity.type.describe(activity.quantity);

    return Dialog(
      backgroundColor: trackerPaper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: trackerInk, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Figtree', color: trackerInk),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFF6D6D1),
                foregroundColor: danger,
                child: Icon(Icons.delete_outline),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text('Hapus aktivitas ini?', style: trackerHeading(22)),
              ),
              const SizedBox(height: 10),
              Text(
                '"$title" pada ${formatShortDate(activity.date)} '
                '(${formatKg(activity.emissionKg)} kg CO₂e) akan dihapus dari '
                'riwayat dan total emisimu.',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: trackerInk,
                        side: const BorderSide(color: trackerInk, width: 2),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: danger,
                        side: const BorderSide(color: danger, width: 2),
                      ),
                      child: const Text(
                        'Hapus',
                        style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
