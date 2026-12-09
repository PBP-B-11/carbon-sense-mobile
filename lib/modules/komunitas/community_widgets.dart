import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../shared/cs_theme.dart';
import 'community_models.dart';

const newsSoft = csInfoSoft;
const newsStrong = csSky;

/// Teks isi dengan Figtree. `fontVariations` diperlukan karena fontnya variabel.
TextStyle communityText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = csInk,
}) => TextStyle(
  fontFamily: 'Figtree',
  fontSize: size,
  fontWeight: weight,
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  height: 1.45,
  color: color,
);

/// Menyamakan font bawaan widget Material (tombol, dsb.) dengan design system:
/// Figtree, dan tebal untuk label tombol.
class CommunityTheme extends StatelessWidget {
  const CommunityTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.apply(fontFamily: 'Figtree');
    return Theme(
      data: theme.copyWith(
        textTheme: text.copyWith(
          labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      child: child,
    );
  }
}

/// Isi snackbar. Warnanya terang karena latar snackbar gelap.
Widget communitySnackText(String message) =>
    Text(message, style: communityText(14, color: csSurface));

/// Membuka tautan di luar aplikasi. Bisa diganti saat tes.
@visibleForTesting
Future<bool> Function(Uri url) launchNewsUrl = (url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// Membuka artikel di browser.
Future<void> openNews(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final uri = Uri.tryParse(url);
  var opened = false;
  // Hanya tautan web; skema lain tidak boleh dijalankan dari data server.
  if (uri != null && (uri.isScheme('https') || uri.isScheme('http'))) {
    try {
      opened = await launchNewsUrl(uri);
    } on PlatformException {
      // Ditangani sama seperti gagal membuka.
    }
  }
  if (!opened) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: communitySnackText('Berita tidak bisa dibuka.')),
      );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String timeAgo(DateTime time, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(time);
  if (difference.inMinutes < 1) return 'baru saja';
  if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
  if (difference.inDays < 1) return '${difference.inHours} jam lalu';
  if (difference.inDays < 7) return '${difference.inDays} hari lalu';
  final local = time.toLocal();
  return '${local.day} ${_months[local.month - 1]} ${local.year}';
}

String initialsOf(String name) =>
    name.characters.take(2).toString().toUpperCase();

class CommunityHeader extends StatelessWidget {
  const CommunityHeader({
    super.key,
    required this.searching,
    required this.onToggleSearch,
  });

  final bool searching;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _title()),
        const SizedBox(width: 12),
        IconButton(
          tooltip: searching ? 'Tutup pencarian' : 'Cari postingan',
          onPressed: onToggleSearch,
          style: IconButton.styleFrom(
            fixedSize: const Size(44, 44),
            backgroundColor: csSurface,
            foregroundColor: csInk,
            side: const BorderSide(color: csInk, width: 2),
          ),
          icon: Icon(searching ? Icons.close : Icons.search),
        ),
      ],
    );
  }

  Widget _title() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Modul 4, Green Community', style: csEyebrow()),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text('Ruang cerita hijau', style: csDisplay()),
        ),
      ],
    );
  }
}

class CommunitySearchField extends StatelessWidget {
  const CommunitySearchField({
    super.key,
    required this.controller,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: color, width: width),
    );

    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: onSubmitted,
      // Server hanya membaca 100 karakter pertama.
      inputFormatters: [LengthLimitingTextInputFormatter(100)],
      style: communityText(15),
      decoration: InputDecoration(
        hintText: 'Cari isi, judul berita, atau penulis',
        hintStyle: communityText(15, color: csMuted),
        prefixIcon: const Icon(Icons.search, color: csMuted),
        filled: true,
        fillColor: csSurface,
        enabledBorder: border(csBorderDefault, 1.5),
        focusedBorder: border(csInk, 2),
      ),
    );
  }
}

/// Chip filter. `null` berarti semua kategori.
class CategoryFilter extends StatelessWidget {
  const CategoryFilter({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final PostCategory? selected;
  final ValueChanged<PostCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final category in <PostCategory?>[null, ...PostCategory.values])
          ChoiceChip(
            label: Text(category?.label ?? 'Semua'),
            selected: category == selected,
            onSelected: (_) => onSelected(category),
            showCheckmark: false,
            labelStyle: communityText(
              13,
              weight: FontWeight.w700,
              color: category == selected ? csSurface : csInk,
            ),
            color: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.selected) ? csInk : csSurface,
            ),
            side: BorderSide(
              color: category == selected ? csInk : csBorderDefault,
              width: 1.5,
            ),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    this.onMenu,
    this.onOpen,
  });

  final CommunityPost post;
  final VoidCallback onLike;

  /// Hanya diisi untuk postingan milik sendiri.
  final VoidCallback? onMenu;

  /// Membuka detail. `null` jika kartu sudah berada di layar detail.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) =>
      GestureDetector(onTap: onOpen, child: _card(context));

  Widget _card(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csBorderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _author(),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(post.content, style: communityText(16)),
          ],
          if (post.hasNews) ...[
            const SizedBox(height: 12),
            NewsPreview(
              source: post.newsSource,
              title: post.newsTitle,
              snippet: post.newsSnippet,
              onTap: post.newsUrl.isEmpty
                  ? null
                  : () => openNews(context, post.newsUrl),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _likeButton(),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: onOpen,
                style: TextButton.styleFrom(
                  foregroundColor: csMuted,
                  disabledForegroundColor: csMuted,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: Text(
                  '${post.commentCount} komentar',
                  style: communityText(
                    13,
                    weight: FontWeight.w700,
                    color: csMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _likeButton() {
    final color = post.isLiked ? csBrand : csMuted;
    return Tooltip(
      message: post.isLiked ? 'Batal suka' : 'Suka',
      child: TextButton.icon(
        onPressed: onLike,
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        icon: Icon(post.isLiked ? Icons.eco : Icons.eco_outlined, size: 18),
        label: Text(
          '${post.likeCount}',
          semanticsLabel: '${post.likeCount} suka',
          style: communityText(13, weight: FontWeight.w700, color: color),
        ),
      ),
    );
  }

  Widget _author() {
    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 22,
            backgroundColor: post.hasNews ? newsSoft : csSuccessSoft,
            child: Text(
              initialsOf(post.author),
              style: communityText(
                14,
                weight: FontWeight.w700,
                color: post.hasNews ? newsStrong : csBrand,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: communityText(15, weight: FontWeight.w700),
              ),
              Text(
                '${post.category.label} · ${timeAgo(post.createdAt)}'
                '${post.isEdited ? ' · diedit' : ''}',
                style: communityText(12, color: csMuted),
              ),
            ],
          ),
        ),
        if (onMenu != null)
          IconButton(
            tooltip: 'Menu postingan',
            onPressed: onMenu,
            icon: const Icon(Icons.more_vert, color: csInk),
          ),
      ],
    );
  }
}

/// Kutipan artikel di dalam postingan.
class NewsPreview extends StatelessWidget {
  const NewsPreview({
    super.key,
    required this.source,
    required this.title,
    required this.snippet,
    this.onTap,
  });

  final String source;
  final String title;
  final String snippet;

  /// Membuka artikel. `null` jika hanya pratinjau.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: newsSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: newsStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (source.isNotEmpty)
            Text(
              source,
              style: communityText(
                12,
                weight: FontWeight.w700,
                color: newsStrong,
              ),
            ),
          Text(title, style: csHeading(16)),
          if (snippet.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              snippet,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: communityText(12, color: newsStrong),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Baca berita',
                  style: communityText(
                    12,
                    weight: FontWeight.w700,
                    color: newsStrong,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.open_in_new, size: 14, color: newsStrong),
              ],
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return card;
    // Ketukan di sini tidak ikut membuka detail postingan.
    return Semantics(
      link: true,
      child: GestureDetector(onTap: onTap, child: card),
    );
  }
}

class CommentTile extends StatelessWidget {
  const CommentTile({super.key, required this.comment, this.onMenu});

  final CommunityComment comment;

  /// Diisi hanya untuk komentar milik pengguna sendiri.
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 18,
            backgroundColor: csSuccessSoft,
            child: Text(
              initialsOf(comment.author),
              style: communityText(11, weight: FontWeight.w700, color: csBrand),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: csSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      comment.author,
                      style: communityText(13, weight: FontWeight.w700),
                    ),
                    Text(
                      timeAgo(comment.createdAt),
                      style: communityText(12, color: csMuted),
                    ),
                  ],
                ),
                Text(comment.content, style: communityText(14)),
              ],
            ),
          ),
        ),
        if (onMenu != null)
          IconButton(
            tooltip: 'Menu komentar',
            onPressed: onMenu,
            icon: const Icon(Icons.more_vert, color: csMuted),
          ),
      ],
    );
  }
}

enum OwnerAction { edit, delete }

/// Menu untuk milik sendiri. [noun] misalnya "postingan" atau "komentar".
Future<OwnerAction?> showOwnerMenu(BuildContext context, String noun) =>
    showModalBottomSheet<OwnerAction>(
      context: context,
      backgroundColor: csSurface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${noun[0].toUpperCase()}${noun.substring(1)}mu',
              style: csHeading(18),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: csInk),
              title: Text('Edit $noun', style: communityText(15)),
              onTap: () => Navigator.pop(context, OwnerAction.edit),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: csDanger),
              title: Text(
                'Hapus $noun',
                style: communityText(15, color: csDanger),
              ),
              onTap: () => Navigator.pop(context, OwnerAction.delete),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// Dialog konfirmasi untuk tindakan yang membuang data.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => CommunityTheme(
      child: AlertDialog(
        backgroundColor: csSurface,
        title: Text(title, style: csHeading(20)),
        content: Text(message, style: communityText(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: csInk),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: csDanger),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
  return confirmed == true;
}

/// Pesan di tengah daftar untuk kondisi kosong atau gagal.
class CommunityMessage extends StatelessWidget {
  const CommunityMessage({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: communityText(15, color: csMuted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: csInk,
                side: const BorderSide(color: csInk, width: 2),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ajakan masuk untuk tamu, sama seperti di tab Challenges.
class CommunityGuestBanner extends StatelessWidget {
  const CommunityGuestBanner({super.key, this.onSignIn});

  /// Membuka tab Profil. Tombol disembunyikan jika `null`.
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
              const CircleAvatar(
                radius: 21,
                backgroundColor: csLichen,
                foregroundColor: csInk,
                child: Icon(Icons.lock_outline, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Masuk untuk ikut bercerita',
                      style: communityText(14, weight: FontWeight.w700),
                    ),
                    Text(
                      'Masuk agar bisa menulis, menyukai, dan berkomentar.',
                      style: communityText(12, color: csMuted),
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

/// Pesan saat tamu mencoba aksi yang butuh akun.
void showSignInPrompt(BuildContext context, VoidCallback? onSignIn) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: communitySnackText(
          'Silakan masuk di tab Profil terlebih dahulu.',
        ),
        // Tanpa ini, snackbar bertombol tidak hilang sendiri.
        persist: false,
        action: onSignIn == null
            ? null
            : SnackBarAction(label: 'Masuk', onPressed: onSignIn),
      ),
    );
}
