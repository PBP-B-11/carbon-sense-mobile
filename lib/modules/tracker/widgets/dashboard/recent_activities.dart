import 'package:flutter/material.dart';

import '../../models/activity.dart';
import '../../utils/theme.dart';
import '../activity_tile.dart';
import '../tracker_card.dart';

/// "Riwayat terbaru": tiga aktivitas terakhir dalam satu kartu, dengan
/// tautan "Lihat semua" ke layar riwayat.
class TrackerRecentActivities extends StatelessWidget {
  const TrackerRecentActivities({
    super.key,
    required this.activities,
    this.onSeeAll,
    this.onActivityTap,
  });

  final List<Activity> activities;
  final VoidCallback? onSeeAll;
  final ValueChanged<Activity>? onActivityTap;

  @override
  Widget build(BuildContext context) {
    final onActivityTap = this.onActivityTap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Riwayat terbaru', style: trackerHeading(22)),
              ),
            ),
            if (onSeeAll != null)
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: trackerGreen,
                  textStyle: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Lihat semua'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TrackerCard(
          padding: EdgeInsets.zero,
          radius: BorderRadius.circular(24),
          // Material transparan agar efek ketuk ActivityTile terlihat.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final (index, activity) in activities.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, thickness: 1, color: trackerLine),
                  ActivityTile(
                    activity: activity,
                    onTap: onActivityTap == null
                        ? null
                        : () => onActivityTap(activity),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
