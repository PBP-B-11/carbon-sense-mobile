import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_motion.dart';

/// Two boxes at the top of the page: current streak and total points.
class ChallengeSummaryRow extends StatelessWidget {
  const ChallengeSummaryRow({super.key, required this.stats});

  final ChallengeStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryBox(
            icon: Icons.local_fire_department_outlined,
            iconColor: csWarningSoft,
            value: stats.streak,
            suffix: ' hari',
            label: 'beruntun',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryBox(
            icon: Icons.star_outline,
            iconColor: csLichen,
            value: stats.points,
            label: 'poin',
          ),
        ),
      ],
    );
  }
}

/// One boxed figure: a round icon, the number (counts up when it changes)
/// and a short label under it.
class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.suffix = '',
  });

  final IconData icon;
  final Color iconColor;
  final int value;
  final String suffix;
  final String label;

  @override
  Widget build(BuildContext context) {
    return CsCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: csInk,
      borderWidth: 2,
      child: Row(
        children: [
          CsIconCircle(icon: icon, size: 36, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CountUpText(
                  value: value,
                  suffix: suffix,
                  style: csHeading(18),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: csMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
