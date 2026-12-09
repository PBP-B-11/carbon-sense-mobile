import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../widgets/challenge_badge_widgets.dart';

/// Full list of badges: earned ones on a card, locked ones greyed out.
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
    return Scaffold(
      backgroundColor: csCanvas,
      body: SafeArea(
        child: CsPageWidth(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    _summaryCard(),
                    const SizedBox(height: 20),
                    Text('Sudah didapat & terkunci', style: csHeading(18)),
                    const SizedBox(height: 12),
                    _badgeGrid(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const CsBackButton(),
          const SizedBox(width: 12),
          Expanded(child: Text('Lencana', style: csHeading(18))),
        ],
      ),
    );
  }

  /// "1 dari 8 didapat", the points, and a progress bar.
  Widget _summaryCard() {
    final earnedCount = badges.where((b) => b.isEarned).length;
    final percent = badges.isEmpty ? 0 : (earnedCount * 100) ~/ badges.length;

    return CsCard(
      borderColor: csInk,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Expanded lets the title wrap instead of overflowing when the
              // user has a large text size.
              Expanded(
                child: Text(
                  '$earnedCount dari ${badges.length} didapat',
                  style: csHeading(18),
                ),
              ),
              const SizedBox(width: 12),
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
    );
  }

  Widget _badgeGrid() {
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 10,
      childAspectRatio: 0.54,
      // The grid sits inside a ListView, so it must size itself and let the
      // ListView do the scrolling.
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final badge in badges)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            decoration: BoxDecoration(
              // Only earned badges get a card; locked ones stay plain.
              color: badge.isEarned ? csSurface : Colors.transparent,
              borderRadius: csCardRadius,
            ),
            child: ChallengeBadgeItem(
              badge: badge,
              circleSize: 72,
              nameSize: 13,
              showRequirement: true,
            ),
          ),
      ],
    );
  }
}
