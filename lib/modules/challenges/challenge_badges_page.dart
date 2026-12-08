import 'package:flutter/material.dart';

import '../shared/cs_theme.dart';
import 'challenges_models.dart';
import 'challenges_widgets.dart';

class ChallengeBadgesPage extends StatelessWidget {
  const ChallengeBadgesPage({
    super.key,
    required this.badges,
    required this.points,
  });

  final List<ChallengeBadge> badges;
  final int points;

  @override
  Widget build(BuildContext context) {
    final earnedCount = badges.where((b) => b.isEarned).length;
    final percent = badges.isEmpty ? 0 : (earnedCount * 100) ~/ badges.length;

    return Scaffold(
      backgroundColor: csCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const CsBackButton(),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Lencana', style: csHeading(18))),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: csSurface,
                      borderRadius: csCardRadius,
                      border: Border.all(color: csInk, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$earnedCount dari ${badges.length} didapat',
                              style: csHeading(18),
                            ),
                            Text(
                              '$points poin',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: csBrand,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CsProgressBar(percent: percent),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Sudah didapat & terkunci', style: csHeading(18)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.54,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final badge in badges)
                        Semantics(
                          label: badgeSemanticLabel(badge),
                          excludeSemantics: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: badge.isEarned
                                  ? csSurface
                                  : Colors.transparent,
                              borderRadius: csCardRadius,
                            ),
                            child: Column(
                              children: [
                                ChallengeBadgeCircle(badge: badge, size: 72),
                                const SizedBox(height: 10),
                                Text(
                                  badge.name,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: badge.isEarned ? csInk : csMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: Text(
                                    badge.requirement,
                                    maxLines: 3,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: csMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
