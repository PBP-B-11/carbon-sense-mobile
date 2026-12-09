import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/community_models.dart';
import 'community_style.dart';
import 'news_launcher.dart';
import 'community_format.dart';
import 'news_preview.dart';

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
