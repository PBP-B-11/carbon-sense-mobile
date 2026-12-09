import 'package:flutter/material.dart';

import '../utils/theme.dart';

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

  /// Desainnya memakai sudut yang sedikit berbeda tiap kartu.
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
