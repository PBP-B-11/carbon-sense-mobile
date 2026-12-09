import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import 'challenge_style.dart';

/// Title block at the top of the challenges page, with the badges shortcut.
class ChallengesHeader extends StatelessWidget {
  const ChallengesHeader({super.key, required this.onBadges});

  final VoidCallback onBadges;

  /// Diameter of the round badges button; 48 is the minimum tap target.
  static const _badgesButtonSize = 48.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Modul 3, Eco-Challenges', style: csEyebrow()),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                // Shrinks the title instead of wrapping it on small screens.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Tantangan hijau', style: csDisplay()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Tooltip(
            message: 'Lencana',
            child: InkWell(
              onTap: onBadges,
              borderRadius: challengePillRadius,
              child: const ChallengeRingIcon(
                icon: Icons.workspace_premium_outlined,
                size: _badgesButtonSize,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A section title, optionally with a [trailing] widget on the right (for
/// example "1 aktif"). The title wraps instead of overflowing.
class ChallengeSectionHeading extends StatelessWidget {
  const ChallengeSectionHeading(
    this.title, {
    super.key,
    this.size = 20,
    this.trailing,
  });

  final String title;
  final double size;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Text(title, style: csHeading(size));
    final end = trailing;
    if (end == null) return text;
    return Row(
      children: [
        Expanded(child: text),
        const SizedBox(width: 12),
        end,
      ],
    );
  }
}

/// Plain card with a short text, optionally with a retry button. Used for
/// "no active challenge", "nothing found" and "loading failed".
class ChallengeMessageCard extends StatelessWidget {
  const ChallengeMessageCard(
    this.message, {
    super.key,
    this.onRetry,
    this.center = false,
  });

  final String message;
  final VoidCallback? onRetry;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final text = Text(message, style: const TextStyle(color: csMuted));
    return CsCard(
      padding: const EdgeInsets.all(18),
      child: onRetry == null
          ? (center ? Center(child: text) : text)
          : Column(
              children: [
                text,
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
    );
  }
}

/// Yellow strip for a problem that does not block the page, e.g. when only
/// the badges failed to load.
class ChallengeNoticeCard extends StatelessWidget {
  const ChallengeNoticeCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return CsCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      color: csWarningSoft,
      borderColor: csAmber,
      borderWidth: 1.5,
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: csInk),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, color: csInk),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Muat ulang')),
        ],
      ),
    );
  }
}

/// Shown instead of the user's challenges when nobody is signed in.
class ChallengeGuestBanner extends StatelessWidget {
  const ChallengeGuestBanner({super.key, this.onSignIn});

  /// Opens the sign-in screen. The button is hidden when this is null.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return CsCard(
      padding: const EdgeInsets.all(16),
      borderColor: csInk,
      borderWidth: 2,
      child: Column(
        children: [
          const Row(
            children: [
              ChallengeRingIcon(
                icon: Icons.lock_outline,
                size: 42,
                color: csLichen,
                borderWidth: 1.5,
                iconSize: 20,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Masuk untuk mulai tantangan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: csInk,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Masuk agar bisa ikut tantangan dan check-in harian.',
                      style: TextStyle(fontSize: 12, color: csMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onSignIn != null) ...[
            const SizedBox(height: 14),
            CsPrimaryButton(
              label: 'Masuk',
              height: challengeSignInButtonHeight,
              onPressed: onSignIn,
            ),
          ],
        ],
      ),
    );
  }
}
