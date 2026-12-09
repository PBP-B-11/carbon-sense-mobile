import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/api_client.dart' show ApiException;
import '../../shared/auth_session.dart';
import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import '../services/challenges_api.dart';
import '../services/expired_session.dart';
import '../widgets/active_challenge_card.dart';
import '../widgets/challenge_badge_widgets.dart';
import '../widgets/challenge_filters.dart';
import '../widgets/challenge_summary.dart';
import '../widgets/challenge_tile.dart';
import '../widgets/challenges_sections.dart';
import 'challenge_badges_page.dart';
import 'challenge_detail_page.dart';

/// Main screen of the Eco-Challenges module.
///
/// From top to bottom: header, the user's own challenge (or a sign-in
/// banner), badges, then the searchable list of all challenges.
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
  final _searchController = TextEditingController();

  // What the user picked in the filter bar ('' means "no filter").
  String _category = '';
  String _sort = '';

  // What is on screen.
  bool _loading = true; // full-page spinner (first load, filter changes)
  bool _busy = false; // a join / check-in request is running
  String? _error; // the challenge list could not be loaded at all
  String? _notice; // something minor failed, the list is still usable

  // Data from the server.
  List<ChallengeItem> _challenges = const [];
  List<ChallengeBadge> _badges = const [];
  UserChallengeProgress? _progress;

  /// The token ([null] for a guest) that [_badges] and [_progress] belong to.
  /// When the user signs out or switches account, that data is cleared first,
  /// so a failed request can never leave the previous user's data on screen.
  String? _dataToken;

  /// Counts loads. When two overlap, only the newest may update the screen.
  int _latestLoadId = 0;

  String? get _token => AuthSession.token.value;
  bool get _isLoggedIn => _token != null && _token!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Reload when the user signs in or out (even from another tab).
    AuthSession.token.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_reload);
    if (widget.client == null) _api.client.close();
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- loading

  /// Loads challenges, badges and the user's progress.
  ///
  /// With [silent] the current content stays visible instead of showing the
  /// spinner; used after an action so the page does not flash.
  Future<void> _reload({bool silent = false}) async {
    if (!mounted) return;
    final loadId = ++_latestLoadId;
    final sentToken = _token; // the token this load authenticates with
    final owner = _isLoggedIn ? sentToken : null;
    setState(() {
      if (!silent) _loading = true;
      _error = null;
      if (_dataToken != owner) {
        // Another account (or none) than the one the data was loaded for.
        _badges = const [];
        _progress = null;
        _dataToken = owner;
      }
    });

    try {
      // The challenge list is essential: if it fails, show the error.
      final challenges = await _api.getChallenges(
        token: _token,
        kategori: _category,
        query: _searchController.text,
        sort: _sort,
      );
      // Badges and progress are extras: if they fail, keep the list anyway.
      final badges = await _loadBadges();
      final progress = await _loadProgress();

      // A newer load started meanwhile (e.g. after a sign-out): drop this one.
      if (!mounted || loadId != _latestLoadId) return;
      setState(() {
        _challenges = challenges;
        _badges = badges.value ?? _badges;
        _progress = progress.value;
        _notice = badges.failed || progress.failed
            ? 'Sebagian data gagal dimuat. Tarik ke bawah untuk memuat ulang.'
            : null;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted || loadId != _latestLoadId) return;
      if (error.statusCode == 401 &&
          sentToken != null &&
          sentToken.isNotEmpty &&
          sentToken == _token) {
        // The saved token was revoked. These endpoints are public, but the
        // server rejects a bad token even so: sign out, which triggers a
        // fresh load as a guest instead of leaving a dead-end error.
        await expireSession();
        return;
      }
      setState(() {
        // After an action the old list is still fine to show.
        if (silent && _challenges.isNotEmpty) {
          _notice = error.message;
        } else {
          _error = error.message;
        }
        _loading = false;
      });
    }
  }

  Future<_Loaded<List<ChallengeBadge>>> _loadBadges() async {
    try {
      return _Loaded(await _api.getBadges(token: _token));
    } on ApiException catch (error) {
      // An expired token is handled by _reload (sign out), not hidden here.
      if (error.statusCode == 401 && _isLoggedIn) rethrow;
      return const _Loaded.failed();
    }
  }

  Future<_Loaded<UserChallengeProgress?>> _loadProgress() async {
    final token = _token;
    if (token == null || token.isEmpty) return const _Loaded(null);
    try {
      return _Loaded(await _api.getProgress(token));
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        // The saved token expired: sign out. That triggers a fresh load.
        await expireSession();
        return const _Loaded(null);
      }
      // Keep what we already know about the user's progress.
      return _Loaded.failed(_progress);
    }
  }

  // ---------------------------------------------------------------- actions

  /// Runs a server action (join / check-in) and then reloads quietly.
  Future<void> _runAction(Future<void> Function(String token) action) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      _notify('Silakan masuk di tab Profil terlebih dahulu.');
      return;
    }
    if (_busy) return;

    setState(() => _busy = true);
    try {
      await action(token);
      await _reload(silent: true);
    } on ApiException catch (error) {
      if (error.statusCode == 401) await expireSession();
      _notify(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join(ChallengeItem item) => _runAction((token) async {
    _notify(await _api.joinChallenge(item.id, token));
  });

  Future<void> _checkIn(String challengeId) => _runAction((token) async {
    final result = await _api.checkInChallenge(challengeId, token);
    _notify(result.fullMessage);
  });

  void _notify(String message, {bool isError = false}) {
    if (mounted) showCsSnackBar(context, title: message, isError: isError);
  }

  // ------------------------------------------------------------- navigation

  Future<void> _openDetail(ChallengeItem item) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChallengeDetailPage(
          item: item,
          api: _api,
          activeProgress: _progress?.active,
          // The detail page stays open after an action, so keep the list
          // behind it up to date without a spinner.
          onChanged: () => _reload(silent: true),
          onSignIn: widget.onSignIn,
        ),
      ),
    );
  }

  void _openBadges() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChallengeBadgesPage(
          badges: _badges,
          points: _progress?.stats.points ?? 0,
        ),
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
              onRefresh: () => _reload(silent: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  ChallengesHeader(onBadges: _openBadges),
                  const SizedBox(height: 16),
                  if (_notice != null) ...[
                    ChallengeNoticeCard(message: _notice!, onRetry: _reload),
                    const SizedBox(height: 12),
                  ],
                  ..._accountSection(),
                  if (_badges.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    BadgesPreviewCard(badges: _badges, onSeeAll: _openBadges),
                  ],
                  const SizedBox(height: 22),
                  Text('Tantangan tersedia', style: csHeading(20)),
                  const SizedBox(height: 10),
                  ChallengeFilterBar(
                    searchController: _searchController,
                    category: _category,
                    sort: _sort,
                    onSearch: _reload,
                    onCategoryChanged: (value) {
                      setState(() => _category = value);
                      _reload();
                    },
                    onSortChanged: (value) {
                      setState(() => _sort = value);
                      _reload();
                    },
                  ),
                  const SizedBox(height: 14),
                  ..._catalogue(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The user's own part: a sign-in banner for guests, otherwise their
  /// stats and active challenge.
  List<Widget> _accountSection() {
    if (!_isLoggedIn) {
      return [ChallengeGuestBanner(onSignIn: widget.onSignIn)];
    }

    final progress = _progress;
    final active = progress?.active;
    return [
      if (progress != null) ...[
        ChallengeSummaryRow(stats: progress.stats),
        const SizedBox(height: 20),
      ],
      Row(
        children: [
          Expanded(child: Text('Tantangan saya', style: csHeading(20))),
          const SizedBox(width: 12),
          Text(
            active == null ? '0 aktif' : '1 aktif',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: csBrand,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (active == null)
        const ChallengeMessageCard(
          'Belum ada tantangan aktif. Pilih tantangan di bawah untuk mulai!',
        )
      else
        _activeCard(active),
    ];
  }

  Widget _activeCard(ActiveChallengeProgress active) {
    // The catalogue entry of the active challenge (null if it is filtered out).
    final item = _challenges
        .where((c) => c.id == active.challengeId)
        .firstOrNull;
    return ActiveChallengeCard(
      active: active,
      item: item,
      streakAtRisk: _progress?.streakAtRisk ?? false,
      busy: _busy,
      onCheckIn: () => _checkIn(active.challengeId),
      onTap: item == null ? null : () => _openDetail(item),
    );
  }

  /// The challenge list, or a spinner / error / "nothing found" message.
  List<Widget> _catalogue() {
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [ChallengeMessageCard(_error!, onRetry: _reload)];
    }
    if (_challenges.isEmpty) {
      return const [
        ChallengeMessageCard('Tidak ada tantangan yang sesuai.', center: true),
      ];
    }

    // Joining is only possible when signed in and nothing else is active.
    final canJoin = _isLoggedIn && _progress?.active == null;
    return [
      for (final item in _challenges) ...[
        ChallengeTile(
          item: item,
          busy: _busy,
          canJoin: canJoin,
          onTap: () => _openDetail(item),
          onJoin: () => _join(item),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

/// Result of one optional request: either a [value] or "failed".
class _Loaded<T> {
  const _Loaded(this.value) : failed = false;

  /// A failed request. [value] is the old data to fall back on, if any.
  const _Loaded.failed([this.value]) : failed = true;

  final T? value;
  final bool failed;
}
