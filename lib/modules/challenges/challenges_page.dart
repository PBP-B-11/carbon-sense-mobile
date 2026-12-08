import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'challenge_badges_page.dart';
import 'challenge_detail_page.dart';
import 'challenges_api.dart';
import 'challenges_models.dart';
import 'challenges_widgets.dart';

class ChallengesPage extends StatefulWidget {
  const ChallengesPage({super.key, this.client, this.onSignIn});

  final http.Client? client;

  /// Opens the sign-in flow (Profil tab) from the guest banner.
  final VoidCallback? onSignIn;

  @override
  State<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends State<ChallengesPage> {
  late final _api = ChallengesApi(widget.client ?? http.Client());
  final _searchController = TextEditingController();

  String _category = '';
  String _sort = '';
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _notice;
  int _loadSeq = 0;

  List<ChallengeItem> _challenges = const [];
  List<ChallengeBadge> _badges = const [];
  UserChallengeProgress? _progress;

  static const _categories = [
    ('', 'Semua'),
    ('transportasi', 'Transportasi'),
    ('energi', 'Energi'),
    ('makanan', 'Makanan'),
  ];

  static const _sorts = [
    ('', 'Urutan default'),
    ('poin', 'Poin tertinggi'),
    ('durasi', 'Durasi terpendek'),
    ('peserta', 'Peserta terbanyak'),
  ];

  @override
  void initState() {
    super.initState();
    AuthSession.token.addListener(_onAuthChanged);
    _loadAll();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onAuthChanged);
    if (widget.client == null) _api.client.close();
    _searchController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) _loadAll();
  }

  String? get _token => AuthSession.token.value;

  /// Loads the catalogue, badges and progress. [silent] keeps the current
  /// content on screen instead of showing the spinner (used after actions).
  Future<void> _loadAll({bool silent = false}) async {
    if (!mounted) return;
    final seq = ++_loadSeq;
    setState(() {
      if (!silent) _loading = true;
      _error = null;
    });

    final token = _token;
    final loggedIn = token != null && token.isNotEmpty;
    var badges = _badges;
    var progress = loggedIn ? _progress : null;
    var partial = false;
    try {
      final challenges = await _api.fetchChallenges(
        token: token,
        kategori: _category,
        query: _searchController.text,
        sort: _sort,
      );
      // Badges and progress are secondary: losing them must not hide the
      // catalogue.
      try {
        badges = await _api.fetchBadges(token: token);
      } on ChallengesApiException {
        partial = true;
      }
      if (loggedIn) {
        try {
          progress = await _api.fetchProgress(token);
        } on ChallengesApiException catch (error) {
          if (error.statusCode == 401) {
            progress = null;
            await AuthSession.set(null);
          } else {
            partial = true;
          }
        }
      }

      // A newer load (e.g. triggered by the sign-out above) supersedes us.
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _challenges = challenges;
        _badges = badges;
        _progress = progress;
        _notice = partial
            ? 'Sebagian data gagal dimuat. Tarik ke bawah untuk memuat ulang.'
            : null;
        _loading = false;
      });
    } on ChallengesApiException catch (error) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        if (silent && _challenges.isNotEmpty) {
          _notice = error.message;
        } else {
          _error = error.message;
        }
        _loading = false;
      });
    }
  }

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
      await _loadAll(silent: true);
    } on ChallengesApiException catch (error) {
      if (error.statusCode == 401) await AuthSession.set(null);
      _notify(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join(ChallengeItem item) => _runAction((token) async {
    final message = await _api.joinChallenge(item.id, token);
    _notify(message);
  });

  Future<void> _checkIn(String challengeId) => _runAction((token) async {
    final result = await _api.checkInChallenge(challengeId, token);
    _notify(result.fullMessage);
  });

  Future<void> _openDetail(ChallengeItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChallengeDetailPage(
          item: item,
          api: _api,
          activeProgress: _progress?.active,
          // The detail page stays open after an action; keep the list behind
          // it current without a spinner.
          onChanged: () => _loadAll(silent: true),
          onSignIn: widget.onSignIn,
        ),
      ),
    );
  }

  void _openBadges() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChallengeBadgesPage(
          badges: _badges,
          points: _progress?.stats.points ?? 0,
        ),
      ),
    );
  }

  void _notify(String message) {
    if (mounted) showChallengeSnackBar(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = _token != null && _token!.isNotEmpty;
    final active = _progress?.active;
    final canJoinNew = isLoggedIn && active == null;

    return Stack(
      children: [
        // Dekorasi lingkaran di pojok kanan atas (Figma C1).
        Positioned(
          top: -130,
          right: -110,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: const BoxDecoration(
                color: csWarningSoft,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _loadAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _Header(onBadges: _openBadges),
                const SizedBox(height: 16),
                if (_notice != null) ...[
                  _NoticeCard(message: _notice!, onRetry: _loadAll),
                  const SizedBox(height: 12),
                ],
                if (!isLoggedIn)
                  _GuestBanner(onSignIn: widget.onSignIn)
                else ...[
                  if (_progress != null) ...[
                    ChallengeSummaryRow(stats: _progress!.stats),
                    const SizedBox(height: 20),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Tantangan saya', style: csHeading(20)),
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
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: csSurface,
                        borderRadius: csCardRadius,
                        border: Border.all(color: csBorderSubtle),
                      ),
                      child: const Text(
                        'Belum ada tantangan aktif. Pilih tantangan di bawah untuk mulai!',
                        style: TextStyle(color: csMuted),
                      ),
                    )
                  else
                    ActiveChallengeCard(
                      active: active,
                      item: _challenges
                          .where((c) => c.id == active.challengeId)
                          .firstOrNull,
                      streakAtRisk: _progress?.streakAtRisk ?? false,
                      busy: _busy,
                      onCheckIn: () => _checkIn(active.challengeId),
                      onTap: () {
                        final match = _challenges.where(
                          (c) => c.id == active.challengeId,
                        );
                        if (match.isNotEmpty) _openDetail(match.first);
                      },
                    ),
                ],
                if (_badges.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  BadgesPreviewCard(badges: _badges, onSeeAll: _openBadges),
                ],
                const SizedBox(height: 22),
                Text('Tantangan tersedia', style: csHeading(20)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _loadAll(),
                        // Rebuild so the clear button follows the text.
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari tantangan...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    _loadAll();
                                  },
                                ),
                          filled: true,
                          fillColor: csSurface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                              color: csBorderDefault,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(color: csBorderSubtle),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Urutkan',
                      initialValue: _sort,
                      onSelected: (value) {
                        setState(() => _sort = value);
                        _loadAll();
                      },
                      itemBuilder: (_) => [
                        for (final (value, label) in _sorts)
                          PopupMenuItem(value: value, child: Text(label)),
                      ],
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: csSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: csBorderSubtle),
                        ),
                        child: const Icon(Icons.sort, color: csInk),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (value, label) in _categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _category == value ? csOnDark : csInk,
                              ),
                            ),
                            selected: _category == value,
                            selectedColor: csInk,
                            backgroundColor: csSurface,
                            showCheckmark: false,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: BorderSide(
                                color: _category == value
                                    ? csInk
                                    : csBorderDefault,
                                width: 1.5,
                              ),
                            ),
                            onSelected: (_) {
                              setState(() => _category = value);
                              _loadAll();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: csSurface,
                      borderRadius: csCardRadius,
                      border: Border.all(color: csBorderSubtle),
                    ),
                    child: Column(
                      children: [
                        Text(_error!, style: const TextStyle(color: csMuted)),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _loadAll,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                else if (_challenges.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: csSurface,
                      borderRadius: csCardRadius,
                      border: Border.all(color: csBorderSubtle),
                    ),
                    child: const Center(
                      child: Text(
                        'Tidak ada tantangan yang sesuai.',
                        style: TextStyle(color: csMuted),
                      ),
                    ),
                  )
                else
                  for (final item in _challenges) ...[
                    ChallengeTile(
                      item: item,
                      busy: _busy,
                      canJoin: canJoinNew,
                      onTap: () => _openDetail(item),
                      onJoin: () => _join(item),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBadges});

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

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: csWarningSoft,
        borderRadius: csCardRadius,
        border: Border.all(color: csAmber, width: 1.5),
      ),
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

class _GuestBanner extends StatelessWidget {
  const _GuestBanner({this.onSignIn});

  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csInk, width: 2),
      ),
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
