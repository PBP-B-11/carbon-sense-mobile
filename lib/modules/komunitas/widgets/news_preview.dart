import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import 'community_style.dart';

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
