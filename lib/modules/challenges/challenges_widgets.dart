import 'package:flutter/material.dart';

import '../shared/cs_theme.dart';
import 'challenges_models.dart';

Color toneBackground(String tone) => switch (tone) {
  'moss' => csSuccessSoft,
  'teal' => const Color(0xFFD6ECEB),
  _ => csWarningSoft,
};

Color toneForeground(String tone) => switch (tone) {
  'moss' => const Color(0xFF245C39),
  'teal' => const Color(0xFF1A5E63),
  _ => const Color(0xFF8A5A00),
};

IconData challengeIconData(String name) => switch (name) {
  'bike' => Icons.pedal_bike_outlined,
  'train-front' || 'train' => Icons.train_outlined,
  'bus' => Icons.directions_bus_outlined,
  'footprints' || 'walk' => Icons.directions_walk_outlined,
  'zap' || 'bolt' => Icons.bolt_outlined,
  'lightbulb' => Icons.lightbulb_outline,
  'plug' => Icons.power_outlined,
  'utensils' || 'salad' => Icons.restaurant_outlined,
  'leaf' || 'sprout' => Icons.eco_outlined,
  'flame' => Icons.local_fire_department_outlined,
  'trophy' => Icons.emoji_events_outlined,
  'award' || 'medal' => Icons.workspace_premium_outlined,
  'tumbler' => Icons.local_drink_outlined,
  'recycle' => Icons.recycling_outlined,
  _ => Icons.emoji_events_outlined,
};

class ChallengeSummaryRow extends StatelessWidget {
  const ChallengeSummaryRow({super.key, required this.stats});

  final ChallengeStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryBox(
            iconBg: csWarningSoft,
            icon: Icons.local_fire_department_outlined,
            value: '${stats.streak} hari',
            label: 'beruntun',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryBox(
            iconBg: csLichen,
            icon: Icons.star_outline,
            value: '${stats.points}',
            label: 'poin',
          ),
        ),
      ],
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.iconBg,
    required this.icon,
    required this.value,
    required this.label,
  });

  final Color iconBg;
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csInk, width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: csInk),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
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

class ActiveChallengeCard extends StatelessWidget {
  const ActiveChallengeCard({
    super.key,
    required this.active,
    required this.streakAtRisk,
    required this.busy,
    required this.onCheckIn,
    required this.onLeave,
    required this.onTap,
  });

  final ActiveChallengeProgress active;
  final bool streakAtRisk;
  final bool busy;
  final VoidCallback onCheckIn;
  final VoidCallback onLeave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: csHeroRadius,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: csSurface,
          borderRadius: csHeroRadius,
          border: Border.all(color: csInk, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (streakAtRisk) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: csWarningSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: csAmber),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: csInk),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Streak berisiko putus! Lakukan check-in hari ini.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: csInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: csSuccessSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_outlined,
                    color: csInk,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tantangan Aktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: csBrand,
                        ),
                      ),
                      Text(active.title, style: csHeading(18)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Berhenti',
                  onPressed: busy ? null : onLeave,
                  icon: const Icon(Icons.close, color: csDanger, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${active.doneDays} dari ${active.totalDays} hari',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: csInk,
                  ),
                ),
                Text('${active.percent}%', style: csHeading(16)),
              ],
            ),
            const SizedBox(height: 8),
            CsProgressBar(percent: active.percent),
            const SizedBox(height: 14),
            ChallengeCheckInButton(
              checkedToday: active.checkedToday,
              busy: busy,
              onPressed: onCheckIn,
            ),
          ],
        ),
      ),
    );
  }
}

class ChallengeCheckInButton extends StatelessWidget {
  const ChallengeCheckInButton({
    super.key,
    required this.checkedToday,
    required this.busy,
    required this.onPressed,
    this.height = 42,
  });

  final bool checkedToday;
  final bool busy;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton.icon(
        onPressed: busy || checkedToday ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: csAmber,
          foregroundColor: csInk,
          disabledBackgroundColor: csSunken,
          disabledForegroundColor: csBorderDefault,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: BorderSide(
              color: checkedToday ? Colors.transparent : csInk,
              width: 1.5,
            ),
          ),
        ),
        icon: Icon(
          checkedToday ? Icons.check_circle : Icons.check_circle_outline,
          size: 18,
        ),
        label: Text(
          checkedToday ? 'Sudah check-in hari ini' : 'Check-in hari ini',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

Future<bool> confirmLeaveChallenge(BuildContext context, String title) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Berhenti dari tantangan?'),
      content: Text('Progres harianmu untuk "$title" akan dihentikan.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(backgroundColor: csDanger),
          child: const Text('Berhenti'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

void showChallengeSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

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
    final preview = badges.take(4).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csHeroRadius,
        border: Border.all(color: csBorderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Lencana', style: csHeading(18)),
              const Spacer(),
              InkWell(
                onTap: onSeeAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '$earnedCount dari ${badges.length} · Lihat semua',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: csBrand,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final badge in preview)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: badge.isEarned ? csAmber : csSunken,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: badge.isEarned ? csInk : csBorderDefault,
                            width: badge.isEarned ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          badge.isEarned
                              ? challengeIconData(badge.icon)
                              : Icons.lock_outline,
                          size: 22,
                          color: badge.isEarned ? csInk : csMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        badge.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badge.isEarned ? csInk : csMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ChallengeTile extends StatelessWidget {
  const ChallengeTile({
    super.key,
    required this.item,
    required this.busy,
    required this.canJoin,
    required this.onTap,
    required this.onJoin,
  });

  final ChallengeItem item;
  final bool busy;
  final bool canJoin;
  final VoidCallback onTap;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: csSurface,
      shape: RoundedRectangleBorder(
        borderRadius: csCardRadius,
        side: BorderSide(
          color: item.isJoined ? csInk : csBorderSubtle,
          width: item.isJoined ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: csCardRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: toneBackground(item.tone),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      challengeIconData(item.icon),
                      size: 18,
                      color: toneForeground(item.tone),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item.title, style: csHeading(17))),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: csAmber,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: csInk, width: 1.5),
                    ),
                    child: Text(
                      '+${item.points}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: csInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: csMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.durationDays} hari · ${item.participants} peserta',
                      style: const TextStyle(fontSize: 12, color: csMuted),
                    ),
                  ),
                  if (item.isJoined)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: csLichen,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Diikuti',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: csInk,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 36,
                      child: FilledButton(
                        onPressed: busy || !canJoin ? null : onJoin,
                        style: FilledButton.styleFrom(
                          backgroundColor: csAmber,
                          foregroundColor: csInk,
                          disabledBackgroundColor: csSunken,
                          disabledForegroundColor: csBorderDefault,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(
                              color: canJoin ? csInk : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                        ),
                        child: const Text(
                          'Ikuti',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
