import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_style.dart';

/// The big card for the challenge the user is doing right now: title,
/// progress and the daily check-in button. Tapping it opens the detail page.
class ActiveChallengeCard extends StatelessWidget {
  const ActiveChallengeCard({
    super.key,
    required this.active,
    required this.streakAtRisk,
    required this.busy,
    required this.onCheckIn,
    this.onTap,
    this.item,
  });

  /// The user's progress (days done, percent, ...).
  final ActiveChallengeProgress active;

  /// Catalogue entry of the same challenge. It supplies the icon, points and
  /// description; the card still works (without them) when it is null.
  final ChallengeItem? item;

  final bool streakAtRisk;

  /// True while a request is running, which disables the check-in button.
  final bool busy;

  final VoidCallback onCheckIn;

  /// Opens the detail page. The card is not tappable when this is null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final detail = item;
    return CsCard(
      onTap: onTap,
      radius: csHeroRadius,
      // Sisi lebih lebar dari biasanya supaya isi tidak mentok di sudut kanan
      // yang sangat melengkung.
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      borderColor: csInk,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (streakAtRisk) const _StreakWarning(),
          _titleRow(detail),
          if (detail != null && detail.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              detail.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: csMuted),
            ),
          ],
          const SizedBox(height: 14),
          _progressRow(),
          const SizedBox(height: 8),
          CsProgressBar(percent: active.percent),
          const SizedBox(height: 16),
          ChallengeCheckInButton(
            checkedToday: active.checkedToday,
            busy: busy,
            onPressed: onCheckIn,
          ),
        ],
      ),
    );
  }

  /// Icon, title and (when known) the points reward.
  Widget _titleRow(ChallengeItem? detail) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CsIconCircle(icon: challengeIconData(detail?.icon ?? 'trophy')),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            active.title,
            style: csHeading(18),
            semanticsLabel: 'Tantangan Aktif: ${active.title}',
          ),
        ),
        if (detail != null) ...[
          const SizedBox(width: 8),
          CsPill('+${detail.points}'),
        ],
      ],
    );
  }

  /// "3 dari 7 hari" on the left, "42%" on the right.
  Widget _progressRow() {
    return Row(
      children: [
        Expanded(
          child: Text(
            '${active.doneDays} dari ${active.totalDays} hari',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: csInk,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text('${active.percent}%', style: csHeading(16)),
      ],
    );
  }
}

/// Yellow warning shown when today's check-in is needed to keep the streak.
class _StreakWarning extends StatelessWidget {
  const _StreakWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
    );
  }
}

/// Green check-in button. It is disabled while busy or once today is done.
class ChallengeCheckInButton extends StatelessWidget {
  const ChallengeCheckInButton({
    super.key,
    required this.checkedToday,
    required this.busy,
    required this.onPressed,
    this.height = 48,
  });

  final bool checkedToday;
  final bool busy;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return CsPrimaryButton(
      height: height,
      icon: checkedToday ? Icons.check_circle : Icons.check,
      label: checkedToday ? 'Sudah check-in hari ini' : 'Check-in hari ini',
      onPressed: busy || checkedToday ? null : onPressed,
    );
  }
}
