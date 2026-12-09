import '../widgets/community_header.dart';
import '../widgets/community_message.dart';
import '../widgets/community_style.dart';
import '../widgets/owner_actions.dart';
import '../widgets/post_card.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../shared/auth_session.dart';
import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../services/community_api.dart';
import '../models/community_models.dart';
import '../widgets/news_widgets.dart';
import 'post_detail_page.dart';
import 'post_form_page.dart';

class KomunitasPage extends StatefulWidget {
  const KomunitasPage({super.key, this.client, this.onSignIn});

  final http.Client? client;

  /// Membuka tab Profil untuk masuk.
  final VoidCallback? onSignIn;

  @override
  State<KomunitasPage> createState() => _KomunitasPageState();
}

class _KomunitasPageState extends State<KomunitasPage> {
  late final _api = CommunityApi(widget.client ?? http.Client());

  final _searchController = TextEditingController();

  List<CommunityPost> _posts = [];
  List<NewsArticle> _news = [];
  PostCategory? _category;
  String _query = '';
  bool _searching = false;
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String? _moreError;

  /// Nama pengguna yang masuk, untuk mengenali postingannya sendiri.
  String? _username;

  /// Postingan yang permintaan sukanya belum selesai.
  final _pendingLikes = <String>{};

  /// Naik setiap memuat ulang, supaya respons lama yang terlambat diabaikan.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    AuthSession.token.addListener(_onAuthChanged);
    _refresh();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onAuthChanged);
    if (widget.client == null) _api.client.close();
    _searchController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    _username = null;
    _reload();
  }

  Future<void> _refresh() async {
    await Future.wait([_reload(), _loadNews()]);
  }

  /// Berita hanya pelengkap: jika gagal, bagiannya tidak tampil.
  Future<void> _loadNews() async {
    try {
      final news = await _api.fetchNews();
      if (mounted) setState(() => _news = news);
    } on CommunityApiException {
      // Berita yang sudah tampil dibiarkan.
    }
  }

  Future<void> _loadUsername() async {
    final token = AuthSession.token.value;
    if (token == null || _username != null || _posts.isEmpty) return;
    try {
      final username = await _api.fetchUsername(token);
      if (!mounted || token != AuthSession.token.value) return;
      setState(() => _username = username);
    } on CommunityApiException {
      // Menu pemilik tidak tampil dulu; dicoba lagi saat feed dimuat ulang.
    }
  }

  Future<CommunityPage<CommunityPost>> _fetch(int page) => _api.fetchPosts(
    page: page,
    category: _category,
    query: _query,
    token: AuthSession.token.value,
  );

  /// Mengganti filter atau kata kunci, lalu memuat dari halaman pertama.
  void _applyFilter(PostCategory? category, String query) {
    if (category == _category && query == _query) return;
    _category = category;
    _query = query;
    // Postingan dari filter sebelumnya tidak boleh tetap tampil.
    _posts = [];
    _hasNext = false;
    _reload();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _searchController.clear();
      _applyFilter(_category, '');
    }
  }

  Future<void> _reload() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _moreError = null;
    });
    try {
      final result = await _fetch(1);
      if (!mounted || generation != _generation) return;
      setState(() {
        _posts = result.items;
        _page = 1;
        _hasNext = result.hasNext;
        _loading = false;
      });
      await _loadUsername();
    } on CommunityApiException catch (error) {
      if (!mounted || generation != _generation) return;
      if (await _endExpiredSession(error)) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext) return;
    final generation = _generation;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final result = await _fetch(_page + 1);
      if (!mounted || generation != _generation) return;
      // Postingan baru menggeser halaman, jadi buang yang sudah tampil.
      final shown = {for (final post in _posts) post.id};
      setState(() {
        _posts = [
          ..._posts,
          ...result.items.where((post) => !shown.contains(post.id)),
        ];
        _page++;
        _hasNext = result.hasNext;
        _loadingMore = false;
      });
    } on CommunityApiException catch (error) {
      if (!mounted || generation != _generation) return;
      if (await _endExpiredSession(error)) return;
      setState(() {
        _moreError = error.message;
        _loadingMore = false;
      });
    }
  }

  Future<void> _toggleLike(CommunityPost post) async {
    final token = requireSignIn(context, widget.onSignIn);
    if (token == null) return;
    if (!_pendingLikes.add(post.id)) return;
    final error = await _api.toggleLike(
      post,
      token: token,
      onChanged: (isLiked, likeCount) {
        if (!mounted || token != AuthSession.token.value) return;
        _showLike(post.id, isLiked, likeCount);
      },
    );
    _pendingLikes.remove(post.id);
    if (error == null || !mounted || token != AuthSession.token.value) return;
    _notify(error.message, isError: true);
    await _endExpiredSession(error);
  }

  void _showLike(String postId, bool isLiked, int likeCount) {
    setState(() {
      _posts = [
        for (final post in _posts)
          post.id == postId
              ? post.copyWith(isLiked: isLiked, likeCount: likeCount)
              : post,
      ];
    });
  }

  void _replacePost(CommunityPost updated) {
    if (!mounted) return;
    setState(() {
      _posts = [
        for (final post in _posts) post.id == updated.id ? updated : post,
      ];
    });
  }

  void _openDetail(CommunityPost post) {
    final onSignIn = widget.onSignIn;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detail) => PostDetailPage(
          api: _api,
          post: post,
          onPostChanged: _replacePost,
          // Tutup detail dulu supaya tab Profil terlihat.
          onSignIn: onSignIn == null
              ? null
              : () {
                  Navigator.of(detail).pop();
                  onSignIn();
                },
        ),
      ),
    );
  }

  /// [article] diisi saat membagikan berita.
  Future<void> _openPostForm([NewsArticle? article]) async {
    if (requireSignIn(context, widget.onSignIn) == null) return;
    final post = await Navigator.of(context).push<CommunityPost>(
      MaterialPageRoute(
        builder: (_) => PostFormPage(api: _api, article: article),
      ),
    );
    if (post == null || !mounted) return;
    // Hapus filter dan pencarian supaya postingan baru terlihat.
    _searchController.clear();
    _searching = false;
    _category = null;
    _query = '';
    _posts = [];
    _hasNext = false;
    _notify('Postingan terkirim.');
    await _reload();
  }

  Future<void> _openPostMenu(CommunityPost post) async {
    final action = await showOwnerMenu(context, 'postingan');
    if (action == null || !mounted) return;
    switch (action) {
      case OwnerAction.edit:
        await _editPost(post);
      case OwnerAction.delete:
        await _deletePost(post);
    }
  }

  Future<void> _editPost(CommunityPost post) async {
    final updated = await Navigator.of(context).push<CommunityPost>(
      MaterialPageRoute(
        builder: (_) => PostFormPage(api: _api, post: post),
      ),
    );
    if (updated == null || !mounted) return;
    final stillMatches = _category == null || updated.category == _category;
    setState(() {
      _posts = [
        for (final item in _posts)
          if (item.id != updated.id) item else if (stillMatches) updated,
      ];
    });
    _notify('Perubahan disimpan.');
  }

  Future<void> _deletePost(CommunityPost post) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Hapus postingan?',
      message: 'Komentar dan sukanya ikut terhapus.',
      confirmLabel: 'Hapus',
    );
    final token = AuthSession.token.value;
    if (!confirmed || token == null || !mounted) return;
    try {
      await _api.deletePost(post.id, token: token);
    } on CommunityApiException catch (error) {
      if (!mounted) return;
      // 404 berarti sudah terhapus, misalnya lewat situs web.
      if (error.statusCode != 404) {
        _notify(error.message, isError: true);
        await _endExpiredSession(error);
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _posts = [
        for (final item in _posts)
          if (item.id != post.id) item,
      ];
      // Halaman di server bergeser, jadi ambil ulang halaman terakhir nanti.
      if (_hasNext) _page--;
    });
    _notify('Postingan dihapus.');
  }

  void _notify(String message, {bool isError = false}) {
    showCsSnackBar(
      context,
      title: message,
      isError: isError,
      bottomOffset: _writeButtonBottom + _writeButtonHeight,
    );
  }

  /// Token kedaluwarsa dihapus; listener lalu memuat ulang feed sebagai tamu.
  Future<bool> _endExpiredSession(CommunityApiException error) async {
    if (error.statusCode != 401 || AuthSession.token.value == null) {
      return false;
    }
    await AuthSession.set(null);
    return true;
  }

  bool _onScroll(ScrollNotification notification) {
    // Setelah gagal, tunggu pengguna menekan "Coba lagi".
    // Kolom pencarian juga bisa di-scroll (horizontal), jadi cek sumbunya.
    if (_moreError == null &&
        notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < 400) {
      _loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return CommunityTheme(
      child: Stack(
        children: [
          const CsDecorCircle(color: csMoss),
          SafeArea(
            bottom: false,
            // Selebar halaman Profil agar tetap rapi di layar lebar.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Stack(
                  children: [
                    _list(),
                    Positioned(
                      right: 20,
                      bottom: _writeButtonBottom,
                      child: _writeButton(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Jarak tombol "Tulis" dari dasar dan tingginya. Snackbar diangkat setinggi
  /// keduanya supaya tidak menutupi tombol.
  static const _writeButtonBottom = 16.0;
  static const _writeButtonHeight = 56.0;

  Widget _writeButton() => FloatingActionButton.extended(
    // Tab lain bisa punya FAB sendiri di IndexedStack yang sama.
    heroTag: 'community-write',
    onPressed: () => _openPostForm(),
    backgroundColor: csPrimary,
    foregroundColor: csOnPrimary,
    shape: const StadiumBorder(side: BorderSide(color: csInk, width: 2)),
    icon: const Icon(Icons.edit_outlined),
    label: const Text('Tulis'),
  );

  /// Disembunyikan saat mencari atau menyaring kategori selain berita.
  bool get _showNews =>
      _news.isNotEmpty &&
      _query.isEmpty &&
      (_category == null || _category == PostCategory.berita);

  Widget _list() {
    return RefreshIndicator(
      color: csBrand,
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            CommunityHeader(
              searching: _searching,
              onToggleSearch: _toggleSearch,
            ),
            const SizedBox(height: 16),
            if (AuthSession.token.value == null) ...[
              CommunityGuestBanner(onSignIn: widget.onSignIn),
              const SizedBox(height: 16),
            ],
            if (_searching) ...[
              CommunitySearchField(
                controller: _searchController,
                onSubmitted: (value) => _applyFilter(_category, value.trim()),
              ),
              const SizedBox(height: 12),
            ],
            CategoryFilter(
              selected: _category,
              onSelected: (category) => _applyFilter(category, _query),
            ),
            const SizedBox(height: 20),
            if (_showNews) ...[
              Text('Berita hangat', style: csHeading(22)),
              const SizedBox(height: 12),
              NewsCarousel(articles: _news, onShare: _openPostForm),
              const SizedBox(height: 24),
            ],
            Text(
              _query.isEmpty ? 'Terbaru' : 'Hasil untuk "$_query"',
              style: csHeading(22),
            ),
            const SizedBox(height: 12),
            ..._feed(),
          ],
        ),
      ),
    );
  }

  List<Widget> _feed() {
    if (_loading && _posts.isEmpty) {
      return const [_Spinner()];
    }
    return [
      if (_error != null)
        CommunityMessage(message: _error!, onRetry: _refresh)
      else if (_posts.isEmpty)
        CommunityMessage(
          message: _category == null && _query.isEmpty
              ? 'Belum ada postingan.'
              : 'Tidak ada postingan yang cocok.',
        ),
      for (final post in _posts)
        Padding(
          key: ValueKey(post.id),
          padding: const EdgeInsets.only(bottom: 16),
          child: PostCard(
            post: post,
            onLike: () => _toggleLike(post),
            onOpen: () => _openDetail(post),
            onMenu: post.author == _username ? () => _openPostMenu(post) : null,
          ),
        ),
      if (_loadingMore) const _Spinner(),
      if (_moreError != null)
        CommunityMessage(message: _moreError!, onRetry: _loadMore),
    ];
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator(color: csBrand)),
  );
}
