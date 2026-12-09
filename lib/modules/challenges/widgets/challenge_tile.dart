import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_style.dart';

/// One row of the "Tantangan tersedia" list. Tapping opens the detail page;
/// the "Ikuti" button joins right away.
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

  /// True while a request is running, which disables the join button.
  final bool busy;

  /// False for guests and for users who already have an active challenge.
  final bool canJoin;

  final VoidCallback onTap;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return CsCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      // A joined challenge gets a thick dark border so it stands out.
      borderColor: item.isJoined ? csInk : csBorderSubtle,
      borderWidth: item.isJoined ? 2 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(challengeIconData(item.icon), size: 20, color: csInk),
              const SizedBox(width: 10),
              Expanded(child: Text(item.title, style: csHeading(18))),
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
                const CsPill(
                  'Diikuti',
                  color: csLichen,
                  borderColor: null,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                )
              else
                _joinButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _joinButton() {
    return SizedBox(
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
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
