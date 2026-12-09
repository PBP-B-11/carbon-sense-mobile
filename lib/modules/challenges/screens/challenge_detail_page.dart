import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api_client.dart' show ApiException;
import '../../shared/auth_session.dart';
import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../services/challenges_api.dart';
import '../services/expired_session.dart';
import '../widgets/active_challenge_card.dart';
import '../widgets/challenge_dialogs.dart';
import '../widgets/challenge_progress_card.dart';
import '../widgets/challenge_style.dart';

/// Detail screen of one challenge. From here the user can join, check in or
/// leave. The page stays open after each action and updates itself.
class ChallengeDetailPage extends StatefulWidget {
  const ChallengeDetailPage({
    super.key,
    required this.item,
    required this.api,
    required this.activeProgress,
    this.onChanged,
    this.onSignIn,
  });

  final ChallengeItem item;
  final ChallengesApi api;

  /// The user's active challenge when the page was opened (null if none).
  final ActiveChallengeProgress? activeProgress;

  /// Called after a join, check-in or leave so the list behind can refresh.
  final VoidCallback? onChanged;

  /// Opens the sign-in flow (Profil tab) for guests.
  final VoidCallback? onSignIn;

  @override
  State<ChallengeDetailPage> createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  bool _busy = false;

  // Copied into the state because it changes after join / leave.
  late ActiveChallengeProgress? _active = widget.activeProgress;

  @override
  void initState() {
    super.initState();
    // If the session ends (e.g. the token expired), show the guest view.
    AuthSession.token.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {
      if (!_isLoggedIn) _active = null;
    });
  }

  String? get _token => AuthSession.token.value;
  bool get _isLoggedIn => _token != null && _token!.isNotEmpty;

  /// The user is doing this very challenge.
  bool get _isThisActive => _active?.challengeId == widget.item.id;

  /// The user is doing a different challenge (only one is allowed at a time).
  bool get _isOtherActive => _active != null && !_isThisActive;

  // ---------------------------------------------------------------- actions

  /// Runs one server action (join / check-in / leave) and then refreshes.
  /// [action] gets the login token and returns the message to show.
  Future<void> _runAction(Future<String> Function(String token) action) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      showCsSnackBar(
        context,
        title: 'Silakan masuk di tab Profil terlebih dahulu.',
        isInfo: true,
      );
      return;
    }
    if (_busy) return;

    setState(() => _busy = true);
    try {
      final message = await action(token);
      if (!mounted) return;
      showCsSnackBar(context, title: message);
      await _refreshProgress(token);
    } on ApiException catch (error) {
      // 401 = the saved token expired, so sign the user out.
      if (error.statusCode == 401) await expireSession();
      if (mounted) {
        showCsSnackBar(context, title: error.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Re-reads the progress so this page shows the result in place, then lets
  /// the list refresh too. If that fails the page would show stale buttons,
  /// so it closes and the list recovers on its own.
  Future<void> _refreshProgress(String token) async {
    try {
      final progress = await widget.api.getProgress(token);
      if (!mounted) return;
      setState(() => _active = progress.active);
      widget.onChanged?.call();
    } on ApiException {
      widget.onChanged?.call();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _join() =>
      _runAction((token) => widget.api.joinChallenge(widget.item.id, token));

  Future<void> _checkIn() => _runAction((token) async {
    final result = await widget.api.checkInChallenge(widget.item.id, token);
    return result.fullMessage;
  });

  Future<void> _leave() async {
    final confirmed = await confirmLeaveChallenge(context, widget.item.title);
    if (!confirmed) return;
    await _runAction(
      (token) => widget.api.leaveChallenge(widget.item.id, token),
    );
  }

  Future<void> _share() async {
    final item = widget.item;
    await Clipboard.setData(
      ClipboardData(
        text:
            'Ikut tantangan "${item.title}" (+${item.points} poin) di Carbon Sense!',
      ),
    );
    if (mounted) {
      showCsSnackBar(context, title: 'Ajakan disalin ke clipboard.');
    }
  }

  void _signIn() {
    Navigator.of(context).pop();
    widget.onSignIn?.call();
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      backgroundColor: csCanvas,
      bottomNavigationBar: _isLoggedIn ? _actionBar() : null,
      body: SafeArea(
        child: CsPageWidth(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    _ChallengeHero(item: item),
                    const SizedBox(height: 18),
                    if (item.badge != null) ...[
                      _BadgeRewardCard(badgeName: item.badge!),
                      const SizedBox(height: 18),
                    ],
                    if (_isThisActive)
                      ChallengeProgressCard(active: _active!)
                    else if (!_isLoggedIn)
                      _guestCard(),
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
          Expanded(child: Text('Detail tantangan', style: csHeading(18))),
          IconButton(
            tooltip: 'Bagikan',
            onPressed: _share,
            icon: const Icon(Icons.ios_share, color: csInk),
          ),
        ],
      ),
    );
  }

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
            CsPrimaryButton(label: 'Masuk', height: 46, onPressed: _signIn),
          ],
        ],
      ),
    );
  }

  /// Bar at the bottom of the screen. What it offers depends on the state:
  /// leave + check-in, join, or "finish your other challenge first".
  Widget _actionBar() {
    final Widget buttons;
    if (_isThisActive) {
      buttons = Row(
        children: [
          _leaveButton(),
          const SizedBox(width: 12),
          Expanded(
            child: ChallengeCheckInButton(
              checkedToday: _active!.checkedToday,
              busy: _busy,
              height: 52,
              onPressed: _checkIn,
            ),
          ),
        ],
      );
    } else {
      buttons = CsPrimaryButton(
        height: 52,
        label: _isOtherActive
            ? 'Selesaikan/hentikan tantangan aktif dulu'
            : 'Ikuti Tantangan',
        onPressed: _busy || _isOtherActive ? null : _join,
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: csSurface,
        border: Border(top: BorderSide(color: csBorderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: buttons,
        ),
      ),
    );
  }

  Widget _leaveButton() {
    return Padding(
      // Same 4px as the shadow under the green button, so they line up.
      padding: const EdgeInsets.only(bottom: 4),
      child: OutlinedButton(
        onPressed: _busy ? null : _leave,
        style: OutlinedButton.styleFrom(
          foregroundColor: csDanger,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          side: const BorderSide(color: csDanger, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Figtree',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: const Text('Berhenti'),
      ),
    );
  }
}

/// Dark green card with the icon, title, description and key numbers.
class _ChallengeHero extends StatelessWidget {
  const _ChallengeHero({required this.item});

  final ChallengeItem item;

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
              CsIconCircle(
                icon: challengeIconData(item.icon),
                size: 52,
                color: csLichen,
              ),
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
