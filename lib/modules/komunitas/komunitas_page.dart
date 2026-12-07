import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'community_api.dart';
import 'community_models.dart';
import 'community_widgets.dart';

class KomunitasPage extends StatefulWidget {
  const KomunitasPage({super.key, this.client});

  final http.Client? client;

  @override
  State<KomunitasPage> createState() => _KomunitasPageState();
}

class _KomunitasPageState extends State<KomunitasPage> {
  late final _api = CommunityApi(widget.client ?? http.Client());

  List<CommunityPost> _posts = [];
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String? _moreError;

  /// Naik setiap memuat ulang, supaya respons lama yang terlambat diabaikan.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    AuthSession.token.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_reload);
    if (widget.client == null) _api.client.close();
    super.dispose();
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
      final result = await _api.fetchPosts(token: AuthSession.token.value);
      if (!mounted || generation != _generation) return;
      setState(() {
        _posts = result.items;
        _page = 1;
        _hasNext = result.hasNext;
        _loading = false;
      });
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
      final result = await _api.fetchPosts(
        page: _page + 1,
        token: AuthSession.token.value,
      );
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
    if (_moreError == null && notification.metrics.extentAfter < 400) {
      _loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: csBrand,
      onRefresh: _reload,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const CommunityHeader(),
            const SizedBox(height: 20),
            Text('Terbaru', style: csHeading(22)),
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
        CommunityMessage(message: _error!, onRetry: _reload)
      else if (_posts.isEmpty)
        const CommunityMessage(message: 'Belum ada postingan.'),
      for (final post in _posts)
        Padding(
          key: ValueKey(post.id),
          padding: const EdgeInsets.only(bottom: 16),
          child: PostCard(post: post),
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
