import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Title block at the top of the challenges page, with the badges shortcut.
class ChallengesHeader extends StatelessWidget {
  const ChallengesHeader({super.key, required this.onBadges});

  final VoidCallback onBadges;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modul 3, Eco-Challenges',
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: csBrand,
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                header: true,
                // Shrinks the title instead of wrapping it on small screens.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Tantangan hijau', style: csHeading(36)),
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
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: csSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: csInk, width: 2),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: csInk,
                ),
              ),
            ),
          ),
        ),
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
    this.retryLabel,
    this.onRetry,
    this.center = false,
  });

  final String message;
  final String? retryLabel;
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
                  child: Text(retryLabel ?? 'Coba lagi'),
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
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: csLichen,
                  shape: BoxShape.circle,
                  border: Border.all(color: csInk, width: 1.5),
                ),
                child: const Icon(Icons.lock_outline, color: csInk, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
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
            CsPrimaryButton(label: 'Masuk', height: 46, onPressed: onSignIn),
          ],
        ],
      ),
    );
  }
}
