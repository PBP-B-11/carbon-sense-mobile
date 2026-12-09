import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../models/community_models.dart';
import 'community_style.dart';
import 'community_format.dart';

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
