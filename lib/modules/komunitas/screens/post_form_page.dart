import '../widgets/community_style.dart';
import '../widgets/news_preview.dart';
import '../widgets/owner_actions.dart';

import 'package:flutter/material.dart';

import '../../shared/auth_session.dart';
import '../../shared/cs_theme.dart';
import '../services/community_api.dart';
import '../models/community_models.dart';
import '../widgets/news_widgets.dart';

/// Layar tulis atau edit postingan. Mengembalikan [CommunityPost] dari server
/// jika berhasil disimpan.
class PostFormPage extends StatefulWidget {
  const PostFormPage({super.key, required this.api, this.post, this.article});

  final CommunityApi api;

  /// Diisi saat mengedit postingan yang sudah ada.
  final CommunityPost? post;

  /// Berita yang sudah dipilih saat membagikan dari "Berita hangat".
  final NewsArticle? article;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  /// Sama dengan batas di server.
  static const _maxLength = 1000;

  final _formKey = GlobalKey<FormState>();
  late final _content = TextEditingController(text: widget.post?.content);
  late PostCategory _category = widget.post?.category ?? PostCategory.tips;
  late NewsArticle? _article = widget.article;
  String? _username;
  String? _error;
  bool _sending = false;

  bool get _editing => widget.post != null;

  /// Postingan berita boleh tanpa caption dan kategorinya terkunci.
  bool get _isNews => widget.post?.hasNews ?? false;

  bool get _canSend =>
      _isNews || _article != null || _content.text.trim().isNotEmpty;

  bool get _dirty => _editing
      ? _content.text != widget.post!.content ||
            _category != widget.post!.category
      : _content.text.trim().isNotEmpty || _article != widget.article;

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

  /// Isi boleh kosong hanya untuk postingan berita.
  String? _validateContent(String? value) {
    if (_isNews || _article != null) return null;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Isi postingan tidak boleh kosong.';
    if (text.length > _maxLength) return 'Maksimal $_maxLength karakter.';
    return null;
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? true)) return;
    final token = AuthSession.token.value;
    if (token == null) {
      setState(() => _error = 'Silakan masuk di tab Profil terlebih dahulu.');
      return;
    }
    // Server memperbarui waktu edit walau isinya sama, jadi jangan kirim.
    if (_editing && !_dirty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final content = _content.text.trim();
      final article = _article;
      final post = article != null
          ? await widget.api.shareNews(
              url: article.url,
              content: content,
              token: token,
            )
          : _editing
          ? await widget.api.updatePost(
              widget.post!.id,
              category: _category,
              content: content,
              token: token,
            )
          : await widget.api.createPost(
              category: _category,
              content: content,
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

  Future<void> _pickNews() async {
    final article = await showNewsPicker(context, widget.api);
    if (article == null || !mounted) return;
    setState(() {
      _article = article;
      _error = null;
    });
  }

  Future<void> _confirmDiscard() async {
    final discard = await confirmDestructive(
      context,
      title: _editing ? 'Buang perubahan?' : 'Buang tulisan?',
      message: _editing
          ? 'Perubahan yang belum disimpan akan hilang.'
          : 'Postingan yang belum dikirim akan hilang.',
      cancelLabel: 'Lanjut menulis',
      confirmLabel: 'Buang',
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return CommunityTheme(
      child: PopScope(
        canPop: !_dirty && !_sending,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_sending) _confirmDiscard();
        },
        child: Scaffold(
          backgroundColor: csCanvas,
          appBar: AppBar(
            backgroundColor: csCanvas,
            leadingWidth: 76,
            leading: Center(
              child: IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                  fixedSize: const Size(44, 44),
                  backgroundColor: csSurface,
                  foregroundColor: csInk,
                  side: const BorderSide(color: csInk, width: 2),
                ),
                icon: const Icon(Icons.close),
              ),
            ),
            title: Text(
              _editing ? 'Edit postingan' : 'Tulis postingan',
              style: csHeading(20),
            ),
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
        if (_isNews)
          Text(
            'Berita (kategori tidak bisa diubah)',
            style: communityText(14, color: csMuted),
          )
        else
          Wrap(
            spacing: 8,
            children: [
              for (final category in PostCategory.values)
                // Postingan lama tidak bisa diubah menjadi berita.
                if (!_editing || category != PostCategory.berita)
                  _categoryChip(category),
            ],
          ),
        const SizedBox(height: 16),
        Text(
          'Tulis sesuatu',
          style: communityText(13, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _content,
            validator: _validateContent,
            enabled: !_sending,
            minLines: 8,
            maxLines: null,
            maxLength: _maxLength,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: communityText(16),
            decoration: InputDecoration(
              hintText: _isNews || _article != null
                  ? 'Tambahkan komentarmu (opsional)'
                  : 'Bagikan tips atau mulai diskusi',
              hintStyle: communityText(16, color: csMuted),
              filled: true,
              fillColor: csSurface,
              enabledBorder: border(1.5),
              disabledBorder: border(1.5),
              focusedBorder: border(2),
            ),
          ),
        ),
        if (!_editing) ...[const SizedBox(height: 16), ..._attachment()],
      ],
    );
  }

  /// Chip "Berita" terpilih selama ada berita yang dilampirkan.
  Widget _categoryChip(PostCategory category) {
    final isNews = category == PostCategory.berita;
    final selected = _article != null
        ? isNews
        : !isNews && category == _category;
    return ChoiceChip(
      label: Text(category.label),
      selected: selected,
      onSelected: _sending
          ? null
          : (_) {
              if (isNews) {
                _pickNews();
              } else {
                setState(() {
                  _category = category;
                  _article = null;
                });
              }
            },
      showCheckmark: false,
      labelStyle: communityText(13, weight: FontWeight.w700),
      color: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? csLichen : csSurface,
      ),
      side: BorderSide(color: selected ? csInk : csBorderDefault, width: 1.5),
      shape: const StadiumBorder(),
    );
  }

  List<Widget> _attachment() {
    final article = _article;
    if (article == null) {
      return [
        Material(
          color: newsSoft,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            enabled: !_sending,
            onTap: _pickNews,
            leading: const Icon(Icons.newspaper_outlined, color: newsStrong),
            title: Text(
              'Lampirkan berita',
              style: communityText(
                15,
                weight: FontWeight.w700,
                color: newsStrong,
              ),
            ),
            subtitle: Text(
              'Pilih dari berita GNews terbaru',
              style: communityText(12, color: newsStrong),
            ),
            trailing: const Icon(Icons.chevron_right, color: newsStrong),
          ),
        ),
      ];
    }
    return [
      NewsPreview(
        source: article.source,
        title: article.title,
        snippet: article.snippet,
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: _sending ? null : () => setState(() => _article = null),
          style: TextButton.styleFrom(foregroundColor: csDanger),
          child: const Text('Batalkan berita'),
        ),
      ),
    ];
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
          onPressed: _canSend && !_sending ? _send : null,
          style: FilledButton.styleFrom(
            backgroundColor: csPrimary,
            foregroundColor: csOnPrimary,
            minimumSize: const Size.fromHeight(52),
          ),
          icon: Icon(_editing ? Icons.check : Icons.send_outlined, size: 18),
          label: Text(
            _sending ? 'Mengirim…' : (_editing ? 'Simpan' : 'Posting'),
          ),
        ),
      ],
    ),
  );
}
