import 'package:flutter/foundation.dart';

import '../../../core/api_client.dart' show ApiException;
import '../../shared/auth_session.dart';
import '../models/challenge_models.dart';
import '../services/challenges_api.dart';
import '../services/expired_session.dart';

/// How a join / check-in / leave ended. The screens only decide what to show.
enum ActionStatus {
  /// The server accepted it.
  done,

  /// The server refused it (or the network failed); the screen was rolled back.
  failed,

  /// Nobody is signed in, so nothing was sent.
  signInRequired,

  /// Another action was still running, so this one was skipped.
  ignored,
}

class ActionOutcome {
  const ActionOutcome(this.status, {this.message = '', this.reconciled = true});

  final ActionStatus status;

  /// Text for a snackbar (empty for [ActionStatus.signInRequired] / ignored).
  final String message;

  /// After a success: true when the follow-up reload also worked, so the
  /// screen now shows the server's own numbers. False means it is still
  /// showing the locally predicted state.
  final bool reconciled;

  bool get isDone => status == ActionStatus.done;
}

/// Everything the Eco-Challenges screens share: the lists, the user's
/// progress, loading / error flags and the actions on them.
///
/// Both the list page and the detail page listen to one controller, so they
/// can never disagree about what the user is doing.
///
/// Two techniques make it feel fast:
/// * Optimistic updates: a join, check-in or leave changes the screen at
///   once and is rolled back if the server refuses it.
/// * A small in-memory cache: a filter that was seen before appears instantly
///   while a fresh copy loads, and stays on screen if the network fails.
class ChallengesController extends ChangeNotifier {
  ChallengesController(this._api) {
    // Reload when the user signs in or out (even from another tab).
    AuthSession.token.addListener(reload);
  }

  final ChallengesApi _api;

  // ------------------------------------------------------------- what to show

  /// Filters picked by the user ('' means "no filter").
  String category = '';
  String sort = '';
  String query = '';

  /// Full-page spinner: first load, or a filter without cached data.
  bool loading = true;

  /// A join / check-in / leave is running (buttons are disabled meanwhile).
  bool busy = false;

  /// The challenge list could not be loaded at all.
  String? error;

  /// Something minor failed; the list is still usable.
  String? notice;

  List<ChallengeItem> challenges = const [];
  List<ChallengeBadge> badges = const [];
  UserChallengeProgress? progress;

  /// Goes up after every confirmed check-in. The UI plays an animation when
  /// it changes.
  int celebrations = 0;

  // ------------------------------------------------------------- bookkeeping

  /// The token ([null] for a guest) that [badges] and [progress] belong to.
  /// When the user signs out or switches account that data is cleared first,
  /// so a failed request can never leave the previous user's data on screen.
  String? _dataToken;

  /// Counts loads. When two overlap, only the newest may update the screen.
  int _latestLoadId = 0;

  /// Goes up whenever the data changes. A rollback is only safe while it has
  /// not moved, otherwise it would erase newer server data.
  int _dataVersion = 0;

  /// Challenge lists already seen, by owner and filter.
  final _cache = <String, List<ChallengeItem>>{};

  /// Whether the last load got the parts a screen cannot do without (the
  /// list and the user's progress). A failed badges request does not count.
  bool _essentialOk = true;

  bool _disposed = false;

  String? get _token => AuthSession.token.value;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  /// The live copy of a challenge (null if the current filter hides it).
  ChallengeItem? itemById(String id) =>
      challenges.where((c) => c.id == id).firstOrNull;

  @override
  void dispose() {
    _disposed = true;
    AuthSession.token.removeListener(reload);
    super.dispose();
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  // ----------------------------------------------------------------- filters

  /// Changing to the filter that is already active sends nothing.
  void setCategory(String value) {
    if (value == category) return;
    category = value;
    reload();
  }

  void setSort(String value) {
    if (value == sort) return;
    sort = value;
    reload();
  }

  /// Searches for [text]. Does nothing when the text is the same as the last
  /// search, unless [force] is set (the user pressed "search" or "retry").
  void search(String text, {bool force = false}) {
    final trimmed = text.trim();
    if (!force && trimmed == query) return;
    query = trimmed;
    reload();
  }

  // ----------------------------------------------------------------- loading

  /// Loads challenges, badges and the user's progress.
  ///
  /// With [silent] the current content stays visible instead of showing the
  /// spinner; used after an action so the page does not flash.
  ///
  /// [fromAction] marks the quiet reload that confirms a join / check-in /
  /// leave; other quiet reloads must not overwrite the screen while an action
  /// is still in flight.
  Future<void> reload({bool silent = false, bool fromAction = false}) async {
    if (_disposed) return;
    final loadId = ++_latestLoadId;
    final sentToken = _token; // the token this load authenticates with
    final owner = isLoggedIn ? sentToken : null;
    _resetForOwner(owner);

    final key = _cacheKey(owner);
    final cached = _cache[key];
    final showCached = !silent && cached != null;
    if (showCached) challenges = cached;
    // Keep what is on screen instead of showing the spinner.
    final keepScreen = silent || cached != null;
    loading = !keepScreen;
    error = null;
    _emit();

    // A newer load started meanwhile (e.g. after a sign-out): drop this one.
    bool superseded() => _disposed || loadId != _latestLoadId;

    try {
      // The challenge list is essential: if it fails, show the error.
      final fresh = await _api.getChallenges(
        token: sentToken,
        category: category,
        query: query,
        sort: sort,
      );
      if (superseded()) return;
      // Badges and progress are extras: if they fail, keep the list anyway.
      final loadedBadges = await _loadBadges(sentToken, owner != null);
      final loadedProgress = await _loadProgress(sentToken, owner != null);
      if (superseded()) return;

      if (busy && !fromAction && keepScreen) {
        // A quiet refresh that began before the action would bring back the
        // numbers from before it, undoing the optimistic update. The action
        // reloads by itself once the server has answered.
        loading = false;
        _emit();
        return;
      }
      _applyLoad(key, fresh, loadedBadges, loadedProgress);
    } on ApiException catch (failure) {
      if (superseded()) return;
      await _onLoadFailed(
        failure,
        sentToken: sentToken,
        signedIn: owner != null,
        hadCache: cached != null,
        silent: silent,
      );
    }
  }

  /// Drops everything loaded for another account (or for a guest) than
  /// [owner], so a failed request can never leave someone else's data shown.
  void _resetForOwner(String? owner) {
    if (_dataToken == owner) return;
    challenges = const [];
    badges = const [];
    progress = null;
    _cache.clear();
    _dataToken = owner;
  }

  /// Commits a successful load to the screen and the cache.
  void _applyLoad(
    String cacheKey,
    List<ChallengeItem> fresh,
    _Loaded<List<ChallengeBadge>> loadedBadges,
    _Loaded<UserChallengeProgress?> loadedProgress,
  ) {
    challenges = fresh;
    _cache[cacheKey] = fresh;
    badges = loadedBadges.value ?? badges;
    progress = loadedProgress.value;
    notice = loadedBadges.failed || loadedProgress.failed
        ? 'Sebagian data gagal dimuat. Tarik ke bawah untuk memuat ulang.'
        : null;
    loading = false;
    _essentialOk = !loadedProgress.failed;
    _dataVersion++;
    _emit();
  }

  /// Shows why the challenge list could not be loaded, keeping whatever is
  /// still worth showing.
  Future<void> _onLoadFailed(
    ApiException failure, {
    required String? sentToken,
    required bool signedIn,
    required bool hadCache,
    required bool silent,
  }) async {
    _essentialOk = false;
    if (signedIn && _isOwnTokenRejected(failure, sentToken)) {
      // The saved token was revoked. These endpoints are public, but the
      // server rejects a bad token even so: sign out, which triggers a
      // fresh load as a guest instead of leaving a dead-end error.
      await expireSession();
      return;
    }
    if (hadCache) {
      // Offline (or the server is down): keep showing the last copy.
      notice = '${failure.message} Menampilkan data tersimpan.';
    } else if (silent && challenges.isNotEmpty) {
      // After an action the old list is still fine to show.
      notice = failure.message;
    } else {
      error = failure.message;
    }
    loading = false;
    _emit();
  }

  /// A 401 for the token that is still signed in. A 401 for an older token
  /// (the user switched account meanwhile) must not sign the new one out.
  bool _isOwnTokenRejected(ApiException f, String? sentToken) =>
      f.statusCode == 401 && sentToken == _token;

  String _cacheKey(String? owner) =>
      '${owner ?? ''}|$category|$sort|${query.trim()}';

  Future<_Loaded<List<ChallengeBadge>>> _loadBadges(
    String? token,
    bool signedIn,
  ) async {
    try {
      return _Loaded(await _api.getBadges(token: token));
    } on ApiException catch (failure) {
      // An expired token is handled by reload (sign out), not hidden here.
      if (failure.statusCode == 401 && signedIn) rethrow;
      return const _Loaded.failed();
    }
  }

  Future<_Loaded<UserChallengeProgress?>> _loadProgress(
    String? token,
    bool signedIn,
  ) async {
    if (!signedIn || token == null || token.isEmpty) {
      return const _Loaded(null);
    }
    try {
      return _Loaded(await _api.getProgress(token));
    } on ApiException catch (failure) {
      if (failure.statusCode == 401) {
        // The saved token expired: signing out triggers a fresh load.
        if (_isOwnTokenRejected(failure, token)) await expireSession();
        return const _Loaded(null);
      }
      // Keep what we already know about the user's progress.
      return _Loaded.failed(progress);
    }
  }

  // ----------------------------------------------------------------- actions

  Future<ActionOutcome> join(
    ChallengeItem item, {
    void Function(String message)? onMessage,
  }) {
    return _act(
      optimistic: () {
        _replaceItem(
          item.id,
          (c) => c.copyWith(isJoined: true, participants: c.participants + 1),
        );
        final current = progress;
        if (current != null) {
          progress = current.withActive(
            ActiveChallengeProgress(
              challengeId: item.id,
              title: item.title,
              doneDays: 0,
              totalDays: item.durationDays,
              percent: 0,
              checkedToday: false,
            ),
          );
        }
      },
      request: (token) => _api.joinChallenge(item.id, token),
      onMessage: onMessage,
    );
  }

  Future<ActionOutcome> checkIn(
    String challengeId, {
    void Function(String message)? onMessage,
  }) {
    return _act(
      optimistic: () {
        final current = progress;
        final active = current?.active;
        if (current == null ||
            active == null ||
            active.challengeId != challengeId) {
          return;
        }
        progress = current.withActive(
          active.afterCheckIn(),
          streakAtRisk: false,
        );
      },
      request: (token) async {
        final result = await _api.checkInChallenge(challengeId, token);
        celebrations++;
        return result.fullMessage;
      },
      onMessage: onMessage,
    );
  }

  Future<ActionOutcome> leave(
    String challengeId, {
    void Function(String message)? onMessage,
  }) {
    return _act(
      optimistic: () {
        _replaceItem(
          challengeId,
          (c) => c.copyWith(
            isJoined: false,
            participants: c.participants > 0 ? c.participants - 1 : 0,
          ),
        );
        final current = progress;
        if (current != null) {
          progress = current.withActive(null, streakAtRisk: false);
        }
      },
      request: (token) => _api.leaveChallenge(challengeId, token),
      onMessage: onMessage,
    );
  }

  /// The shared shape of every action: change the screen, ask the server,
  /// then either confirm with a quiet reload or roll the screen back.
  Future<ActionOutcome> _act({
    required void Function() optimistic,
    required Future<String> Function(String token) request,
    void Function(String message)? onMessage,
  }) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      return const ActionOutcome(ActionStatus.signInRequired);
    }
    if (busy) return const ActionOutcome(ActionStatus.ignored);

    final owner = _dataToken;
    final savedChallenges = challenges;
    final savedProgress = progress;

    optimistic();
    // Cached lists would still show the old join state.
    _cache.clear();
    busy = true;
    _dataVersion++;
    final version = _dataVersion;
    _emit();

    try {
      final message = await request(token);
      // Tell the user now; the quiet reload below can take a moment.
      onMessage?.call(message);
      await reload(silent: true, fromAction: true);
      return ActionOutcome(
        ActionStatus.done,
        message: message,
        reconciled: _essentialOk && error == null,
      );
    } on ApiException catch (failure) {
      await _rollbackOrResync(
        failure,
        token: token,
        owner: owner,
        version: version,
        savedChallenges: savedChallenges,
        savedProgress: savedProgress,
      );
      return ActionOutcome(ActionStatus.failed, message: failure.message);
    } finally {
      busy = false;
      _emit();
    }
  }

  /// Undoes the optimistic update of a refused action, but only while that
  /// is safe: restoring the saved copy after newer data arrived would erase it.
  Future<void> _rollbackOrResync(
    ApiException failure, {
    required String token,
    required String? owner,
    required int version,
    required List<ChallengeItem> savedChallenges,
    required UserChallengeProgress? savedProgress,
  }) async {
    if (_isOwnTokenRejected(failure, token)) {
      // The saved token expired: signing out clears the screen.
      await expireSession();
    } else if (_dataToken == owner && _dataVersion == version) {
      challenges = savedChallenges;
      progress = savedProgress;
      _dataVersion++;
    } else {
      // Another account or a refresh changed the data: load the truth again.
      await reload(silent: true, fromAction: true);
    }
  }

  void _replaceItem(String id, ChallengeItem Function(ChallengeItem) change) {
    challenges = [for (final c in challenges) c.id == id ? change(c) : c];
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
