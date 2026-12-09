import 'package:flutter/material.dart';

import '../../shared/auth_session.dart';
import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../state/challenges_controller.dart';
import '../widgets/active_challenge_card.dart';
import '../widgets/challenge_dialogs.dart';
import '../widgets/challenge_feedback.dart';
import '../widgets/challenge_motion.dart';
import '../widgets/challenge_progress_card.dart';
import '../widgets/challenge_quick_actions.dart';
import '../widgets/challenge_style.dart';
import '../widgets/challenge_subpage.dart';

/// Height of the buttons in the bottom action bar.
const _actionHeight = 52.0;

/// Detail screen of one challenge. From here the user can join, check in or
/// leave. The page stays open after each action and updates itself.
///
/// It reads everything from the same [ChallengesController] as the list
/// behind it, so the two can never show different things.
class ChallengeDetailPage extends StatefulWidget {
  const ChallengeDetailPage({
    super.key,
    required this.item,
    required this.controller,
    this.onSignIn,
    this.heroTag,
  });

  /// The challenge as it was when the page opened. Used when the controller no
  /// longer lists it (for example the list is filtered).
  final ChallengeItem item;

  final ChallengesController controller;

  /// Opens the sign-in flow (Profil tab) for guests.
  final VoidCallback? onSignIn;

  /// When set, the icon is a [Hero] with this tag, flying in from the tile.
  final String? heroTag;

  @override
  State<ChallengeDetailPage> createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  ChallengesController get _controller => widget.controller;

  /// The live copy (participants and join state change after an action).
  ChallengeItem get _item =>
      _controller.itemById(widget.item.id) ?? widget.item;

  bool get _isLoggedIn => _controller.isLoggedIn;

  /// The user's active challenge. A signed-out user has none, even during the
  /// moment before the controller has cleared its data.
  ActiveChallengeProgress? get _active =>
      _isLoggedIn ? _controller.progress?.active : null;

  /// The user is doing this very challenge.
  bool get _isThisActive => _active?.challengeId == widget.item.id;

  /// The user is doing a different challenge (only one is allowed at a time).
  bool get _isOtherActive => _active != null && !_isThisActive;

  @override
  void initState() {
    super.initState();
    // Sign-out changes what this page offers, even if the controller has not
    // finished clearing its data yet.
    AuthSession.token.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------- actions

  Future<void> _perform(
    Future<ActionOutcome> Function(void Function(String message) onMessage) run,
  ) async {
    final outcome = await runChallengeAction(context, run, signInAsInfo: true);
    // The quiet reload failed, so this page cannot be sure what it shows.
    // Showing possibly stale buttons is worse than closing the page; the list
    // behind it recovers on its own.
    if (mounted &&
        outcome.status == ActionStatus.done &&
        !outcome.reconciled &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _join() =>
      _perform((onMessage) => _controller.join(_item, onMessage: onMessage));

  Future<void> _checkIn() => _perform(
    (onMessage) => _controller.checkIn(widget.item.id, onMessage: onMessage),
  );

  Future<void> _leave() async {
    final confirmed = await confirmLeaveChallenge(context, widget.item.title);
    if (!confirmed) return;
    await _perform(
      (onMessage) => _controller.leave(widget.item.id, onMessage: onMessage),
    );
  }

  Future<void> _share() => copyChallengeInvite(context, widget.item);

  void _signIn() {
    Navigator.of(context).pop();
    widget.onSignIn?.call();
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => ChallengeSubpage(
        title: 'Detail tantangan',
        action: IconButton(
          tooltip: 'Bagikan',
          onPressed: _share,
          icon: const Icon(Icons.ios_share, color: csInk),
        ),
        bottomBar: _isLoggedIn
            ? _ActionBarFrame(child: _actionButtons())
            : null,
        children: [
          _ChallengeHero(item: _item, heroTag: widget.heroTag),
          const SizedBox(height: 18),
          ..._details,
        ],
      ),
    );
  }

  /// The parts under the hero: reward, then progress (or a sign-in prompt).
  List<Widget> get _details => [
    if (_item.badge != null) ...[
      _BadgeRewardCard(badgeName: _item.badge!),
      const SizedBox(height: 18),
    ],
    if (_isThisActive)
      CheckInCelebration(
        trigger: _controller.celebrations,
        child: ChallengeProgressCard(active: _active!),
      )
    else if (!_isLoggedIn)
      _guestCard(),
  ];

  Widget _guestCard() {
    return CsCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masuk untuk mengikuti tantangan ini.',
            style: TextStyle(color: csMuted),
          ),
          if (widget.onSignIn != null) ...[
            const SizedBox(height: 12),
            CsPrimaryButton(
              label: 'Masuk',
              height: challengeSignInButtonHeight,
              onPressed: _signIn,
            ),
          ],
        ],
      ),
    );
  }

  /// What the bottom bar offers depends on the state: leave + check-in, join,
  /// or "finish your other challenge first".
  Widget _actionButtons() {
    if (_isThisActive) {
      return Row(
        children: [
          ChallengeLeaveButton(
            height: _actionHeight,
            onPressed: _controller.busy ? null : _leave,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ChallengeCheckInButton(
              checkedToday: _active!.checkedToday,
              busy: _controller.busy,
              height: _actionHeight,
              onPressed: _checkIn,
            ),
          ),
        ],
      );
    }
    return CsPrimaryButton(
      height: _actionHeight,
      label: _isOtherActive
          ? 'Selesaikan/hentikan tantangan aktif dulu'
          : 'Ikuti Tantangan',
      onPressed: _controller.busy || _isOtherActive ? null : _join,
    );
  }
}

/// White strip with a top border that holds the bottom action buttons.
class _ActionBarFrame extends StatelessWidget {
  const _ActionBarFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: csSurface,
        border: Border(top: BorderSide(color: csBorderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: child,
        ),
      ),
    );
  }
}

/// Dark green card with the icon, title, description and key numbers.
class _ChallengeHero extends StatelessWidget {
  const _ChallengeHero({required this.item, this.heroTag});

  final ChallengeItem item;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: csLeaf,
        borderRadius: csHeroRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _icon(),
              // Flexible + FittedBox: the pill shrinks instead of overflowing
              // next to the icon on a narrow screen with large text.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CsPill(
                    '+${item.points} poin',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(item.title, style: csHeading(24, color: csOnDark)),
          const SizedBox(height: 8),
          Text(
            item.description,
            style: const TextStyle(fontSize: 14, height: 1.45, color: csOnDark),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _HeroFact(Icons.people_outline, '${item.participants} peserta'),
              _HeroFact(
                Icons.eco_outlined,
                'Hemat ~${item.estimatedSavingKg.toStringAsFixed(1)} kg CO2e',
              ),
              _HeroFact(Icons.schedule, '${item.durationDays} hari'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _icon() {
    final circle = CsIconCircle(
      icon: challengeIconData(item.icon),
      size: 52,
      color: csLichen,
    );
    final tag = heroTag;
    return tag == null ? circle : Hero(tag: tag, child: circle);
  }
}

/// Small icon + text pair used on the dark hero card.
class _HeroFact extends StatelessWidget {
  const _HeroFact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: csLichen),
        const SizedBox(width: 5),
        // Flexible lets a long label wrap on a narrow screen or with large
        // text instead of overflowing the Wrap that holds it.
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: csLichen,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Hadiah lencana" card naming the badge earned by finishing the challenge.
class _BadgeRewardCard extends StatelessWidget {
  const _BadgeRewardCard({required this.badgeName});

  final String badgeName;

  @override
  Widget build(BuildContext context) {
    return CsCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const CsIconCircle(icon: Icons.workspace_premium_outlined, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hadiah lencana',
                  style: TextStyle(fontSize: 12, color: csMuted),
                ),
                Text(badgeName, style: csHeading(16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
