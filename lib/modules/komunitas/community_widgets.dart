import 'package:flutter/material.dart';

import '../shared/cs_theme.dart';
import 'community_models.dart';

const _newsSoft = Color(0xFFD6EAEF);
const _newsStrong = Color(0xFF0D5267);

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

class CommunityHeader extends StatelessWidget {
  const CommunityHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Modul 4, Green Community',
          style: csHeading(
            15,
            color: csBrand,
          ).copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text('Ruang cerita hijau', style: csHeading(34)),
        ),
      ],
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});

  final CommunityPost post;

  @override
  Widget build(BuildContext context) {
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
          if (post.hasNews) ...[const SizedBox(height: 12), _news()],
          const SizedBox(height: 12),
          Row(
            children: [
              _count(
                post.isLiked ? Icons.eco : Icons.eco_outlined,
                '${post.likeCount}',
                '${post.likeCount} suka',
                post.isLiked ? csBrand : csMuted,
              ),
              const SizedBox(width: 20),
              _count(
                Icons.chat_bubble_outline,
                '${post.commentCount} komentar',
                '${post.commentCount} komentar',
                csMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _author() {
    final initials = post.author.characters.take(2).toString().toUpperCase();
    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 22,
            backgroundColor: post.hasNews ? _newsSoft : csSuccessSoft,
            child: Text(
              initials,
              style: communityText(
                14,
                weight: FontWeight.w700,
                color: post.hasNews ? _newsStrong : csBrand,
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
                '${post.category.label} · ${timeAgo(post.createdAt)}',
                style: communityText(12, color: csMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _news() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _newsSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _newsStrong),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (post.newsSource.isNotEmpty)
          Text(
            post.newsSource,
            style: communityText(
              12,
              weight: FontWeight.w700,
              color: _newsStrong,
            ),
          ),
        Text(post.newsTitle, style: csHeading(16)),
        if (post.newsSnippet.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            post.newsSnippet,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: communityText(12, color: _newsStrong),
          ),
        ],
      ],
    ),
  );

  Widget _count(IconData icon, String text, String label, Color color) =>
      Semantics(
        label: label,
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              text,
              style: communityText(13, weight: FontWeight.w700, color: color),
            ),
          ],
        ),
      );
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
