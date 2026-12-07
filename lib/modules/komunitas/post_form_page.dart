import 'package:flutter/material.dart';

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'community_api.dart';
import 'community_models.dart';
import 'community_widgets.dart';

/// Layar tulis postingan. Mengembalikan [CommunityPost] jika berhasil dikirim.
class PostFormPage extends StatefulWidget {
  const PostFormPage({super.key, required this.api});

  final CommunityApi api;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  /// Sama dengan batas di server.
  static const _maxLength = 1000;

  final _content = TextEditingController();
  PostCategory _category = PostCategory.tips;
  String? _username;
  String? _error;
  bool _sending = false;

  bool get _hasText => _content.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _content.addListener(() => setState(() {}));
    _loadUsername();
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _loadUsername() async {
    final token = AuthSession.token.value;
    if (token == null) return;
    try {
      final username = await widget.api.fetchUsername(token);
      if (mounted) setState(() => _username = username);
    } on CommunityApiException {
      // Nama hanya hiasan; postingan tetap bisa dikirim tanpanya.
    }
  }

  Future<void> _send() async {
    final token = AuthSession.token.value;
    if (token == null) {
      setState(() => _error = 'Silakan masuk di tab Profil terlebih dahulu.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final post = await widget.api.createPost(
        category: _category,
        content: _content.text.trim(),
        token: token,
      );
      if (mounted) Navigator.of(context).pop(post);
    } on CommunityApiException catch (error) {
      if (error.statusCode == 401) await AuthSession.set(null);
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _sending = false;
      });
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: csSurface,
        title: Text('Buang tulisan?', style: csHeading(20)),
        content: const Text('Postingan yang belum dikirim akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut menulis'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: csDanger),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasText && !_sending,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_sending) _confirmDiscard();
      },
      child: Scaffold(
        backgroundColor: csCanvas,
        appBar: AppBar(
          backgroundColor: csCanvas,
          leading: IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close, color: csInk),
          ),
          title: Text('Tulis postingan', style: csHeading(20)),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _fields()),
              _sendBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields() {
    OutlineInputBorder border(double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: csInk, width: width),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        if (_username != null) ...[
          Text(_username!, style: communityText(15, weight: FontWeight.w700)),
          Text(
            'Terlihat oleh semua pengguna',
            style: communityText(12, color: csMuted),
          ),
          const SizedBox(height: 16),
        ],
        Text('Kategori', style: communityText(13, weight: FontWeight.w700)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            // Kategori berita hanya dibuat lewat bagikan berita.
            for (final category in [PostCategory.tips, PostCategory.diskusi])
              ChoiceChip(
                label: Text(category.label),
                selected: category == _category,
                onSelected: _sending
                    ? null
                    : (_) => setState(() => _category = category),
                showCheckmark: false,
                labelStyle: communityText(13, weight: FontWeight.w700),
                color: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? csLichen
                      : csSurface,
                ),
                side: BorderSide(
                  color: category == _category ? csInk : csBorderDefault,
                  width: 1.5,
                ),
                shape: const StadiumBorder(),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Tulis sesuatu',
          style: communityText(13, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _content,
          enabled: !_sending,
          minLines: 8,
          maxLines: null,
          maxLength: _maxLength,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          style: communityText(16),
          decoration: InputDecoration(
            hintText: 'Bagikan tips atau mulai diskusi',
            hintStyle: communityText(16, color: csMuted),
            filled: true,
            fillColor: csSurface,
            enabledBorder: border(1.5),
            disabledBorder: border(1.5),
            focusedBorder: border(2),
          ),
        ),
      ],
    );
  }

  Widget _sendBar() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
    decoration: const BoxDecoration(
      color: csSurface,
      border: Border(top: BorderSide(color: csBorderSubtle)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: communityText(13, color: csDanger),
            ),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton.icon(
          onPressed: _hasText && !_sending ? _send : null,
          style: FilledButton.styleFrom(
            backgroundColor: csBrand,
            foregroundColor: csSurface,
            minimumSize: const Size.fromHeight(52),
          ),
          icon: const Icon(Icons.send_outlined, size: 18),
          label: Text(_sending ? 'Mengirim…' : 'Posting'),
        ),
      ],
    ),
  );
}
