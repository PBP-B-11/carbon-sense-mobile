import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_style.dart';

/// Description read out by screen readers. Earned vs. locked is otherwise
/// only visible through colour and the lock icon.
String badgeSemanticLabel(ChallengeBadge badge) =>
    '${badge.name}, ${badge.isEarned ? 'sudah didapat' : 'masih terkunci'}. '
    '${badge.requirement}';

/// Round badge picture: earned = amber disc, locked = dashed grey disc.
class ChallengeBadgeCircle extends StatelessWidget {
  const ChallengeBadgeCircle({
    super.key,
    required this.badge,
    required this.size,
  });

  final ChallengeBadge badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!badge.isEarned) {
      return CsDashedCircle(
        size: size,
        child: Icon(Icons.lock_outline, size: size * 0.42, color: csMuted),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: csAmber,
        shape: BoxShape.circle,
        border: Border.all(color: csInk, width: 2),
      ),
      child: Icon(
        challengeIconData(badge.icon),
        size: size * 0.42,
        color: csInk,
      ),
    );
  }
}

/// A badge picture with its name underneath. Used in both the preview card
/// and the full badges page.
class ChallengeBadgeItem extends StatelessWidget {
  const ChallengeBadgeItem({
    super.key,
    required this.badge,
    this.circleSize = 56,
    this.nameSize = 11,
    this.showRequirement = false,
  });

  final ChallengeBadge badge;
  final double circleSize;
  final double nameSize;

  /// Also show how to earn the badge (used on the full badges page).
  final bool showRequirement;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: badgeSemanticLabel(badge),
      // The label above already says everything, so skip the child texts.
      excludeSemantics: true,
      child: Column(
        children: [
          ChallengeBadgeCircle(badge: badge, size: circleSize),
          SizedBox(height: showRequirement ? 10 : 6),
          Text(
            badge.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: nameSize,
              fontWeight: FontWeight.w700,
              color: badge.isEarned ? csInk : csMuted,
            ),
          ),
          if (showRequirement) ...[
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                badge.requirement,
                maxLines: 3,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: csMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card on the main page showing the first four badges and a link to all.
class BadgesPreviewCard extends StatelessWidget {
  const BadgesPreviewCard({
    super.key,
    required this.badges,
    required this.onSeeAll,
  });

  final List<ChallengeBadge> badges;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) return const SizedBox.shrink();
    final earnedCount = badges.where((b) => b.isEarned).length;

    return CsCard(
      radius: csHeroRadius,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Lencana', style: csHeading(18)),
              const SizedBox(width: 8),
              // Tautan boleh turun baris di layar sempit atau teks besar.
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: onSeeAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '$earnedCount dari ${badges.length} · Lihat semua',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: csBrand,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            // Align the circles at the top even when one name wraps to 2 lines.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final badge in badges.take(4))
                Expanded(child: ChallengeBadgeItem(badge: badge)),
            ],
          ),
        ],
      ),
    );
  }
}
