import 'package:flutter/material.dart';

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'community_api.dart';
import 'community_models.dart';
import 'community_widgets.dart';

/// Detail postingan beserta komentarnya.
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.api,
    required this.post,
    required this.onPostChanged,
  });

  final CommunityApi api;
  final CommunityPost post;

  /// Dipanggil saat jumlah suka atau komentar berubah, agar feed ikut berubah.
  final ValueChanged<CommunityPost> onPostChanged;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  /// Sama dengan batas di server.
  static const _maxLength = 500;

  final _input = TextEditingController();
  late CommunityPost _post = widget.post;

  /// Urutan dari server: terbaru dulu. Ditampilkan terbalik.
  List<CommunityComment> _comments = [];
  int _page = 0;
  bool _hasOlder = false;
  bool _loading = false;
  bool _sending = false;
  bool _liking = false;
  String? _loadError;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// Memuat postingan terbaru dan halaman komentar pertama.
  Future<void> _load() async {
    final token = AuthSession.token.value;
    try {
      final post = await widget.api.fetchPost(_post.id, token: token);
      if (!mounted) return;
      _update(post);
      await _loadComments(reset: true);
    } on CommunityApiException catch (error) {
      await _handleLoadError(error);
    }
  }

  Future<void> _loadComments({bool reset = false}) async {
    if (_loading) return;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await widget.api.fetchComments(
        _post.id,
        page: page,
        token: AuthSession.token.value,
      );
      if (!mounted) return;
      // Komentar baru menggeser halaman, jadi buang yang sudah tampil.
      final shown = reset ? <int>{} : {for (final c in _comments) c.id};
      setState(() {
        _comments = [
          if (!reset) ..._comments,
          ...result.items.where((c) => !shown.contains(c.id)),
        ];
        _page = page;
        _hasOlder = result.hasNext;
        _loading = false;
      });
    } on CommunityApiException catch (error) {
      await _handleLoadError(error);
    }
  }

  Future<void> _handleLoadError(CommunityApiException error) async {
    if (error.statusCode == 401 && AuthSession.token.value != null) {
      await AuthSession.set(null);
      if (!mounted) return;
      // Coba lagi sebagai tamu.
      setState(() => _loading = false);
      return _load();
    }
    if (!mounted) return;
    setState(() {
      _loadError = error.message;
      _loading = false;
    });
  }

  void _update(CommunityPost post) {
    setState(() => _post = post);
    widget.onPostChanged(post);
  }

  Future<void> _toggleLike() async {
    final token = AuthSession.token.value;
    if (token == null) {
      _notify('Silakan masuk di tab Profil terlebih dahulu.');
      return;
    }
    if (_liking) return;
    _liking = true;
    final error = await widget.api.toggleLike(
      _post,
      token: token,
      onChanged: (isLiked, likeCount) {
        if (!mounted || token != AuthSession.token.value) return;
        _update(_post.copyWith(isLiked: isLiked, likeCount: likeCount));
      },
    );
    _liking = false;
    if (error == null || !mounted) return;
    _notify(error.message);
    if (error.statusCode == 401) await AuthSession.set(null);
  }

  Future<void> _send() async {
    final token = AuthSession.token.value;
    if (token == null) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      final comment = await widget.api.createComment(
        _post.id,
        content: _input.text.trim(),
        token: token,
      );
      if (!mounted) return;
      _input.clear();
      setState(() {
        _comments = [comment, ..._comments];
        _sending = false;
      });
      _update(_post.copyWith(commentCount: _post.commentCount + 1));
    } on CommunityApiException catch (error) {
      if (error.statusCode == 401) await AuthSession.set(null);
      if (!mounted) return;
      setState(() {
        _sendError = error.message;
        _sending = false;
      });
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: csCanvas,
      appBar: AppBar(
        backgroundColor: csCanvas,
        title: Text('Postingan', style: csHeading(20)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: csBrand,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  children: [
                    PostCard(post: _post, onLike: _toggleLike),
                    const SizedBox(height: 24),
                    Text(
                      'Komentar (${_post.commentCount})',
                      style: csHeading(20),
                    ),
                    const SizedBox(height: 12),
                    ..._commentList(),
                  ],
                ),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: AuthSession.token,
              builder: (context, token, _) => _inputBar(token != null),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _commentList() => [
    if (_hasOlder && !_loading && _loadError == null)
      Center(
        child: TextButton(
          onPressed: _loadComments,
          style: TextButton.styleFrom(foregroundColor: csBrand),
          child: const Text('Lihat komentar sebelumnya'),
        ),
      ),
    if (_loading)
      const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(color: csBrand)),
      ),
    if (_loadError != null)
      CommunityMessage(message: _loadError!, onRetry: _load),
    if (!_loading && _loadError == null && _comments.isEmpty && _page > 0)
      const CommunityMessage(message: 'Belum ada komentar.'),
    for (final comment in _comments.reversed)
      Padding(
        key: ValueKey(comment.id),
        padding: const EdgeInsets.only(bottom: 12),
        child: CommentTile(comment: comment),
      ),
  ];

  Widget _inputBar(bool signedIn) {
    final canSend = !_sending && _input.text.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: csSurface,
        border: Border(top: BorderSide(color: csBorderSubtle)),
      ),
      child: !signedIn
          ? Text(
              'Masuk lewat tab Profil untuk berkomentar.',
              textAlign: TextAlign.center,
              style: communityText(14, color: csMuted),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_sendError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _sendError!,
                        style: communityText(13, color: csDanger),
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _commentField()),
                    const SizedBox(width: 12),
                    IconButton.filled(
                      tooltip: 'Kirim komentar',
                      onPressed: canSend ? _send : null,
                      style: IconButton.styleFrom(
                        fixedSize: const Size(48, 48),
                        backgroundColor: csBrand,
                        foregroundColor: csSurface,
                      ),
                      icon: const Icon(Icons.send_outlined),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _commentField() {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: color, width: width),
    );

    return TextField(
      controller: _input,
      enabled: !_sending,
      minLines: 1,
      maxLines: 4,
      maxLength: _maxLength,
      textCapitalization: TextCapitalization.sentences,
      style: communityText(15),
      decoration: InputDecoration(
        hintText: 'Tulis komentar…',
        hintStyle: communityText(15, color: csMuted),
        // Penghitung karakter disembunyikan agar kolom tetap ringkas.
        counterText: '',
        filled: true,
        fillColor: csCanvas,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: border(csBorderDefault, 1.5),
        disabledBorder: border(csBorderDefault, 1.5),
        focusedBorder: border(csInk, 2),
      ),
    );
  }
}
