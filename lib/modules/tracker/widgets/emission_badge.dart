import 'package:flutter/material.dart';

import '../models/emission_level.dart';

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
