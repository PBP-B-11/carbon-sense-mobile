import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_motion.dart';
import 'challenge_style.dart';

/// Progress of the active challenge: "3 dari 7 hari", a bar and (for
/// challenges of up to 7 days) one dot per day.
class ChallengeProgressCard extends StatelessWidget {
  const ChallengeProgressCard({super.key, required this.active});

  final ActiveChallengeProgress active;

  /// Seven dots fit on a phone screen; longer challenges only get the bar.
  static const _maxDayDots = 7;

  @override
  Widget build(BuildContext context) {
    final showDays = active.totalDays > 0 && active.totalDays <= _maxDayDots;
    return CsCard(
      borderColor: csInk,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${active.doneDays} dari ${active.totalDays} hari',
                  style: csHeading(18),
                ),
              ),
              const SizedBox(width: 12),
              CountUpText(
                value: active.percent,
                suffix: '%',
                style: csHeading(18, color: csBrand),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedChallengeBar(percent: active.percent),
          if (showDays) ...[
            const SizedBox(height: 16),
            // The dots shrink on a narrow screen so all of them always fit.
            LayoutBuilder(
              builder: (context, constraints) {
                final size = _dotSize(constraints.maxWidth);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var day = 0; day < active.totalDays; day++)
                      _dayDot(day, size),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  /// One day: a check mark if done, a dashed circle if it is today's turn,
  /// otherwise an empty grey circle. [day] starts at 0.
  Widget _dayDot(int day, double size) {
    final isDone = day < active.doneDays;
    // The server counts check-ins, so the next day to do is `doneDays`.
    final isToday = day == active.doneDays && !active.checkedToday;

    // The cell is exactly as wide as the dot, so a large text size can never
    // widen the row; the label shrinks to fit instead.
    return SizedBox(
      width: size,
      child: Column(
        children: [
          // A day that just became "done" pops in.
          PopSwitcher(
            stateKey: isDone ? 'done' : (isToday ? 'today' : 'todo'),
            child: isDone
                ? ChallengeRingIcon(
                    icon: Icons.check,
                    size: size,
                    color: csAmber,
                    iconSize: size / 2,
                  )
                : isToday
                ? CsDashedCircle(size: size, fill: csSurface, dashColor: csInk)
                : _emptyDot(size),
          ),
          const SizedBox(height: 6),
          // Labelled H1, H2, ... because the server counts check-ins, not
          // calendar days, so weekday names would be wrong after a missed day.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'H${day + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                color: isToday ? csInk : csMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Normal dot size, shrunk when [available] width cannot fit every dot
  /// with a small gap between them.
  double _dotSize(double available) {
    const normal = 36.0;
    const minGap = 2.0;
    final days = active.totalDays;
    final fit = (available - (days - 1) * minGap) / days;
    return fit.clamp(0.0, normal);
  }

  Widget _emptyDot(double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: csSunken, shape: BoxShape.circle),
    );
  }
}
