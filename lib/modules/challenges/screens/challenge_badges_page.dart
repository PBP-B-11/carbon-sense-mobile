import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../widgets/challenge_badge_widgets.dart';
import '../widgets/challenge_motion.dart';
import '../widgets/challenge_style.dart';
import '../widgets/challenge_subpage.dart';
import '../widgets/challenges_sections.dart';

const _columns = 3;
const _crossSpacing = 10.0;

/// Normal cell shape: width / height.
const _cellAspect = 0.54;

/// Part of a cell's height that does not grow with the text size: padding,
/// badge circle and gaps.
const _cellFixedHeight = 114.0;

/// Part of a cell's height taken by the name (2 lines) and the requirement
/// (3 lines) at the normal text size.
const _cellTextHeight = 90.0;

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
    return ChallengeSubpage(
      title: 'Lencana',
      children: [
        _summaryCard(),
        const SizedBox(height: 20),
        const ChallengeSectionHeading('Sudah didapat & terkunci', size: 18),
        const SizedBox(height: 12),
        _badgeGrid(context),
      ],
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
          ChallengeSectionHeading(
            '$earnedCount dari ${badges.length} didapat',
            size: 18,
            trailing: Text('$points poin', style: challengeAccentLabel),
          ),
          const SizedBox(height: 12),
          AnimatedChallengeBar(percent: percent),
        ],
      ),
    );
  }

  Widget _badgeGrid(BuildContext context) {
    // Each cell is as tall as its content needs. With a large text size the
    // fixed aspect ratio alone would cut off the requirement text.
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth =
            (constraints.maxWidth - (_columns - 1) * _crossSpacing) / _columns;
        final cellHeight = math.max(
          cellWidth / _cellAspect,
          _cellFixedHeight + textScaler.scale(_cellTextHeight),
        );
        return GridView.count(
          crossAxisCount: _columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: _crossSpacing,
          childAspectRatio: cellWidth / cellHeight,
          // The grid sits inside a ListView, so it must size itself and let
          // the ListView do the scrolling.
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final badge in badges) _BadgeCell(badge: badge)],
        );
      },
    );
  }
}

/// One badge in the grid. Only earned badges get a card; locked ones stay
/// plain.
class _BadgeCell extends StatelessWidget {
  const _BadgeCell({required this.badge});

  final ChallengeBadge badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: badge.isEarned ? csSurface : Colors.transparent,
        borderRadius: csCardRadius,
      ),
      child: ChallengeBadgeItem(
        badge: badge,
        circleSize: 72,
        nameSize: 13,
        showRequirement: true,
      ),
    );
  }
}
