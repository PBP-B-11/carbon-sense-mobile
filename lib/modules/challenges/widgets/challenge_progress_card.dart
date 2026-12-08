import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';

/// Progress of the active challenge: "3 dari 7 hari", a bar and (for
/// challenges of up to 7 days) one dot per day.
class ChallengeProgressCard extends StatelessWidget {
  const ChallengeProgressCard({super.key, required this.active});

  final ActiveChallengeProgress active;

  @override
  Widget build(BuildContext context) {
    // Seven dots fit on a phone screen; longer challenges only get the bar.
    final showDays = active.totalDays > 0 && active.totalDays <= 7;
    return CsCard(
      borderColor: csInk,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${active.doneDays} dari ${active.totalDays} hari',
                style: csHeading(18),
              ),
              Text('${active.percent}%', style: csHeading(18, color: csBrand)),
            ],
          ),
          const SizedBox(height: 10),
          CsProgressBar(percent: active.percent),
          if (showDays) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var day = 0; day < active.totalDays; day++) _dayDot(day),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// One day: a check mark if done, a dashed circle if it is today's turn,
  /// otherwise an empty grey circle. [day] starts at 0.
  Widget _dayDot(int day) {
    final isDone = day < active.doneDays;
    // The server counts check-ins, so the next day to do is `doneDays`.
    final isToday = day == active.doneDays && !active.checkedToday;

    return Column(
      children: [
        if (isDone)
          _dot(
            color: csAmber,
            border: Border.all(color: csInk, width: 2),
            child: const Icon(Icons.check, size: 18, color: csInk),
          )
        else if (isToday)
          const CsDashedCircle(size: 36, fill: csSurface, dashColor: csInk)
        else
          _dot(color: csSunken),
        const SizedBox(height: 6),
        // Labelled H1, H2, ... because the server counts check-ins, not
        // calendar days, so weekday names would be wrong after a missed day.
        Text(
          'H${day + 1}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: isToday ? csInk : csMuted,
          ),
        ),
      ],
    );
  }

  Widget _dot({required Color color, BoxBorder? border, Widget? child}) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border,
      ),
      child: child,
    );
  }
}
