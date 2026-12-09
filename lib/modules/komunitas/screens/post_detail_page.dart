import '../widgets/comment_tile.dart';
import '../widgets/community_message.dart';
import '../widgets/community_style.dart';
import '../widgets/owner_actions.dart';
import '../widgets/post_card.dart';

import 'package:flutter/material.dart';

import '../../shared/auth_session.dart';
import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../services/community_api.dart';
import '../models/community_models.dart';

/// Detail postingan beserta komentarnya.
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.api,
    required this.post,
    required this.onPostChanged,
    this.onSignIn,
  });

  final CommunityApi api;
  final CommunityPost post;

  /// Dipanggil saat jumlah suka atau komentar berubah, agar feed ikut berubah.
  final ValueChanged<CommunityPost> onPostChanged;

  /// Menutup layar ini lalu membuka tab Profil.
  final VoidCallback? onSignIn;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  /// Sama dengan batas di server.
  static const _maxLength = 500;

  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  // Untuk mengukur tinggi kolom ketik saat mengangkat snackbar.
  final _inputBarKey = GlobalKey();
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
  String? _username;

  /// Komentar yang sedang diedit di kolom input.
  CommunityComment? _editing;

  /// Tulisan komentar baru yang disisihkan selama mengedit.
  String _draft = '';

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    _load();
    _loadUsername();
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  Future<void> _loadUsername() async {
    final token = AuthSession.token.value;
    if (token == null) return;
    try {
      final username = await widget.api.fetchUsername(token);
      if (mounted) setState(() => _username = username);
    } on CommunityApiException {
      // Tanpa nama, menu komentar saja yang tidak muncul.
    }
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
    final token = requireSignIn(context, widget.onSignIn);
    if (token == null) return;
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
    _notify(error.message, isError: true);
    if (error.statusCode == 401) await AuthSession.set(null);
  }

  /// Mengirim komentar baru, atau menyimpan komentar yang sedang diedit.
  Future<void> _send() async {
    final token = AuthSession.token.value;
    if (token == null) return;
    final editing = _editing;
    final content = _input.text.trim();
    // Tanpa perubahan tidak perlu dikirim ke server.
    if (editing != null && content == editing.content.trim()) {
      _stopEditing();
      return;
    }
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      final comment = editing == null
          ? await widget.api.createComment(
              _post.id,
              content: content,
              token: token,
            )
          : await widget.api.updateComment(
              editing.id,
              content: content,
              token: token,
            );
      if (!mounted) return;
      if (editing == null) {
        _input.clear();
        setState(() {
          _comments = [comment, ..._comments];
          _sending = false;
        });
        _update(_post.copyWith(commentCount: _post.commentCount + 1));
        _notify('Komentar terkirim.');
      } else {
        setState(() {
          _comments = [
            for (final c in _comments) c.id == comment.id ? comment : c,
          ];
          _sending = false;
        });
        _stopEditing();
        _notify('Komentar diperbarui.');
      }
    } on CommunityApiException catch (error) {
      if (error.statusCode == 401) await AuthSession.set(null);
      if (!mounted) return;
      setState(() => _sending = false);
      if (editing != null && error.statusCode == 404) {
        _remove(editing);
        _notify('Komentar sudah tidak ada.', isError: true);
      } else {
        setState(() => _sendError = error.message);
      }
    }
  }

  Future<void> _openMenu(CommunityComment comment) async {
    if (_sending) return;
    final action = await showOwnerMenu(context, 'komentar');
    if (action == null || !mounted) return;
    switch (action) {
      case OwnerAction.edit:
        _startEditing(comment);
      case OwnerAction.delete:
        await _delete(comment);
    }
  }

  void _startEditing(CommunityComment comment) {
    if (_editing == null) _draft = _input.text;
    setState(() {
      _editing = comment;
      _sendError = null;
    });
    _input.text = comment.content;
    _inputFocus.requestFocus();
  }

  void _stopEditing() {
    setState(() {
      _editing = null;
      _sendError = null;
    });
    _input.text = _draft;
    _draft = '';
  }

  Future<void> _delete(CommunityComment comment) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Hapus komentar?',
      message: 'Komentar yang dihapus tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
    );
    final token = AuthSession.token.value;
    if (!confirmed || token == null || !mounted) return;
    try {
      await widget.api.deleteComment(comment.id, token: token);
    } on CommunityApiException catch (error) {
      // 404 berarti sudah terhapus, misalnya lewat web.
      if (error.statusCode != 404) {
        if (error.statusCode == 401) await AuthSession.set(null);
        if (!mounted) return;
        setState(() {});
        _notify(error.message, isError: true);
        return;
      }
    }
    if (!mounted) return;
    _remove(comment);
    _notify('Komentar dihapus.');
  }

  void _remove(CommunityComment comment) {
    if (!_comments.any((c) => c.id == comment.id)) return;
    if (_editing?.id == comment.id) _stopEditing();
    setState(() {
      _comments = [..._comments.where((c) => c.id != comment.id)];
      // Komentar lama naik satu posisi, jadi halaman terakhir dimuat ulang.
      if (_hasOlder && _page > 0) _page--;
    });
    _update(_post.copyWith(commentCount: _post.commentCount - 1));
  }

  void _notify(String message, {bool isError = false}) {
    showCsSnackBar(
      context,
      title: message,
      isError: isError,
      // Kolom ketik komentar ada di dasar body, jadi snackbar diangkat di
      // atasnya. Tingginya diukur karena berubah saat mengedit atau sebagai tamu.
      bottomOffset: _inputBarKey.currentContext?.size?.height ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CommunityTheme(
      child: Scaffold(
        backgroundColor: csCanvas,
        appBar: AppBar(
          backgroundColor: csCanvas,
          leadingWidth: 76,
          leading: const Center(child: CsBackButton()),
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
        child: CommentTile(
          comment: comment,
          onMenu: AuthSession.token.value != null && comment.author == _username
              ? () => _openMenu(comment)
              : null,
        ),
      ),
  ];

  Widget _inputBar(bool signedIn) {
    final canSend = !_sending && _input.text.trim().isNotEmpty;
    return Container(
      key: _inputBarKey,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: csSurface,
        border: Border(top: BorderSide(color: csBorderSubtle)),
      ),
      child: !signedIn
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Masuk lewat tab Profil untuk berkomentar.',
                  textAlign: TextAlign.center,
                  style: communityText(14, color: csMuted),
                ),
                if (widget.onSignIn != null) ...[
                  const SizedBox(height: 8),
                  CsPrimaryButton(
                    label: 'Masuk',
                    height: 46,
                    onPressed: widget.onSignIn,
                  ),
                ],
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_editing != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mengedit komentar',
                          style: communityText(13, weight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: _sending ? null : _stopEditing,
                        style: TextButton.styleFrom(foregroundColor: csInk),
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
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
                      tooltip: _editing == null
                          ? 'Kirim komentar'
                          : 'Simpan komentar',
                      onPressed: canSend ? _send : null,
                      style: IconButton.styleFrom(
                        fixedSize: const Size(48, 48),
                        backgroundColor: csPrimary,
                        foregroundColor: csOnPrimary,
                      ),
                      icon: Icon(
                        _editing == null ? Icons.send_outlined : Icons.check,
                      ),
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
      focusNode: _inputFocus,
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
