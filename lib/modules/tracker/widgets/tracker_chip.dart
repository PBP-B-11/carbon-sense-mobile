import 'package:flutter/material.dart';

import '../utils/theme.dart';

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
    final Color background;
    final Color foreground;
    if (!selected) {
      background = trackerPaper;
      foreground = trackerInk;
    } else if (strong) {
      background = trackerInk;
      foreground = trackerPaper;
    } else {
      background = trackerLime;
      foreground = trackerInk;
    }
    const shape = StadiumBorder(
      side: BorderSide(color: trackerInk, width: 1.5),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          // Chip lime terpilih mendapat bayangan padat seperti tombol.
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
