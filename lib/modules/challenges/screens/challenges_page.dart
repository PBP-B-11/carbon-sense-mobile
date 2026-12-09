import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../services/challenges_api.dart';
import '../state/challenges_controller.dart';
import '../widgets/active_challenge_card.dart';
import '../widgets/challenge_badge_widgets.dart';
import '../widgets/challenge_feedback.dart';
import '../widgets/challenge_filters.dart';
import '../widgets/challenge_motion.dart';
import '../widgets/challenge_quick_actions.dart';
import '../widgets/challenge_style.dart';
import '../widgets/challenge_summary.dart';
import '../widgets/challenge_tile.dart';
import '../widgets/challenges_sections.dart';
import 'challenge_badges_page.dart';
import 'challenge_detail_page.dart';

/// Main screen of the Eco-Challenges module.
///
/// From top to bottom: header, the user's own challenge (or a sign-in
/// banner), badges, then the searchable list of all challenges. The width is
/// capped like the other modules, so it stays near the navigation pill.
///
/// The page only draws what the [ChallengesController] holds and forwards the
/// user's taps to it.
class ChallengesPage extends StatefulWidget {
  const ChallengesPage({super.key, this.client, this.onSignIn});

  /// Lets tests pass a fake HTTP client. The app uses a real one.
  final http.Client? client;

  /// Opens the sign-in flow (Profil tab) from the guest banner.
  final VoidCallback? onSignIn;

  @override
  State<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends State<ChallengesPage> {
  late final _api = ChallengesApi(widget.client ?? http.Client());
  late final _controller = ChallengesController(_api);
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.reload();
  }

  @override
  void dispose() {
    _controller.dispose();
    if (widget.client == null) _api.client.close();
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- actions

  Future<void> _join(ChallengeItem item) => runChallengeAction(
    context,
    (onMessage) => _controller.join(item, onMessage: onMessage),
  );

  Future<void> _checkIn(String challengeId) => runChallengeAction(
    context,
    (onMessage) => _controller.checkIn(challengeId, onMessage: onMessage),
  );

  // ------------------------------------------------------------- navigation

  /// [fromTile] lets the tile's icon fly to the detail page. It is off for the
  /// active card, because the same challenge also has a tile elsewhere on the
  /// screen and the icon would fly in from there.
  Future<void> _openDetail(ChallengeItem item, {bool fromTile = false}) {
    return Navigator.of(context).push<void>(
      ChallengePageRoute(
        builder: (_) => ChallengeDetailPage(
          item: item,
          controller: _controller,
          onSignIn: widget.onSignIn,
          heroTag: fromTile ? challengeHeroTag(item.id) : null,
        ),
      ),
    );
  }

  void _openBadges() {
    Navigator.of(context).push<void>(
      ChallengePageRoute(
        builder: (_) => ChallengeBadgesPage(
          badges: _controller.badges,
          points: _controller.progress?.stats.points ?? 0,
        ),
      ),
    );
  }

  void _openQuickActions(ChallengeItem item, {required bool canJoin}) {
    unawaited(
      showChallengeQuickActions(
        context,
        item: item,
        canJoin: canJoin && !_controller.busy,
        onJoin: () => unawaited(_join(item)),
        onOpenDetail: () => unawaited(_openDetail(item, fromTile: true)),
      ),
    );
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const CsDecorCircle(color: csWarningSoft),
        SafeArea(
          bottom: false,
          child: CsPageWidth(
            child: RefreshIndicator(
              onRefresh: () => _controller.reload(silent: true),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: _content(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget get _notice => ChallengeNoticeCard(
    message: _controller.notice!,
    onRetry: _controller.reload,
  );

  List<Widget> _content() {
    return [
      ChallengesHeader(onBadges: _openBadges),
      const SizedBox(height: 16),
      if (_controller.notice != null) ...[_notice, const SizedBox(height: 12)],
      ..._accountSection(),
      ..._badgesPreview(),
      const SizedBox(height: 22),
      ..._catalogueSection(),
    ];
  }

  List<Widget> _badgesPreview() {
    if (_controller.badges.isEmpty) return const [];
    return [
      const SizedBox(height: 18),
      BadgesPreviewCard(badges: _controller.badges, onSeeAll: _openBadges),
    ];
  }

  List<Widget> _catalogueSection() {
    return [
      const ChallengeSectionHeading('Tantangan tersedia'),
      const SizedBox(height: 10),
      ChallengeFilterBar(
        // Sections above come and go (notice, summary, badges). The key keeps
        // this widget, its focus and its pending search when they do.
        key: const ValueKey('challenge-filters'),
        searchController: _searchController,
        category: _controller.category,
        sort: _controller.sort,
        onSearch: _controller.search,
        onCategoryChanged: _controller.setCategory,
        onSortChanged: _controller.setSort,
      ),
      const SizedBox(height: 14),
      _catalogue(),
    ];
  }

  /// The user's own part: a sign-in banner for guests, otherwise their
  /// stats and active challenge.
  List<Widget> _accountSection() {
    if (!_controller.isLoggedIn) {
      return [ChallengeGuestBanner(onSignIn: widget.onSignIn)];
    }

    final progress = _controller.progress;
    final active = progress?.active;
    return [
      if (progress != null) ...[
        ChallengeSummaryRow(stats: progress.stats),
        const SizedBox(height: 20),
      ],
      ChallengeSectionHeading(
        'Tantangan saya',
        trailing: Text(
          active == null ? '0 aktif' : '1 aktif',
          style: challengeAccentLabel,
        ),
      ),
      const SizedBox(height: 10),
      ChallengeStateSwitcher(
        stateKey: active == null ? 'none' : 'active',
        child: active == null
            ? const ChallengeMessageCard(
                'Belum ada tantangan aktif. Pilih tantangan di bawah untuk mulai!',
              )
            : _activeCard(active),
      ),
    ];
  }

  Widget _activeCard(ActiveChallengeProgress active) {
    // The catalogue entry of the active challenge (null if it is filtered out).
    final item = _controller.itemById(active.challengeId);
    return CheckInCelebration(
      trigger: _controller.celebrations,
      child: ActiveChallengeCard(
        active: active,
        item: item,
        streakAtRisk: _controller.progress?.streakAtRisk ?? false,
        busy: _controller.busy,
        onCheckIn: () => _checkIn(active.challengeId),
        onTap: item == null ? null : () => _openDetail(item),
      ),
    );
  }

  /// The challenge list, or a spinner / error / "nothing found" message. The
  /// parts fade into each other when the state changes.
  Widget _catalogue() {
    if (_controller.loading) return _loadingState();
    final error = _controller.error;
    if (error != null) return _errorState(error);
    if (_controller.challenges.isEmpty) return _emptyState();
    return _challengeList();
  }

  Widget _loadingState() {
    return const ChallengeStateSwitcher(
      stateKey: 'loading',
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _errorState(String error) {
    return ChallengeStateSwitcher(
      stateKey: 'error',
      child: ChallengeMessageCard(error, onRetry: _controller.reload),
    );
  }

  Widget _emptyState() {
    return const ChallengeStateSwitcher(
      stateKey: 'empty',
      child: ChallengeMessageCard(
        'Tidak ada tantangan yang sesuai.',
        center: true,
      ),
    );
  }

  Widget _challengeList() {
    // Joining is only possible when signed in and nothing else is active.
    final canJoin =
        _controller.isLoggedIn && _controller.progress?.active == null;
    return ChallengeStateSwitcher(
      stateKey: 'list',
      child: Column(
        children: [
          for (final (index, item) in _controller.challenges.indexed) ...[
            _listEntry(index, item, canJoin: canJoin),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  /// One tile, joinable by swiping it to the right.
  Widget _listEntry(int index, ChallengeItem item, {required bool canJoin}) {
    return SwipeToJoin(
      key: ValueKey(item.id),
      itemId: item.id,
      enabled: canJoin && !item.isJoined && !_controller.busy,
      onJoin: () => unawaited(_join(item)),
      child: FadeSlideIn(
        index: index,
        child: ChallengeTile(
          item: item,
          busy: _controller.busy,
          canJoin: canJoin,
          onTap: () => _openDetail(item, fromTile: true),
          onJoin: () => unawaited(_join(item)),
          onLongPress: () => _openQuickActions(item, canJoin: canJoin),
        ),
      ),
    );
  }
}
