import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import '../services/community_api.dart';
import '../models/community_models.dart';
import 'community_format.dart';
import 'community_message.dart';
import 'community_style.dart';
import 'news_launcher.dart';

/// Sumber dan umur berita, misalnya "Kompas · 2 jam lalu".
String _meta(NewsArticle article) => [
  if (article.source.isNotEmpty) article.source,
  if (article.publishedAt != null) timeAgo(article.publishedAt!),
].join(' · ');

/// Deretan "Berita hangat" yang digeser ke samping.
class NewsCarousel extends StatelessWidget {
  const NewsCarousel({
    super.key,
    required this.articles,
    required this.onShare,
  });

  final List<NewsArticle> articles;
  final ValueChanged<NewsArticle> onShare;

  @override
  Widget build(BuildContext context) {
    // Agar di web dan desktop bisa digeser memakai mouse.
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Tinggi kartu mengikuti judul terpanjang, juga saat teks diperbesar.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [for (final article in articles) _card(context, article)],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, NewsArticle article) => SizedBox(
    width: 250,
    // Material sendiri, agar efek hover digambar di kartu, bukan di belakangnya.
    child: Material(
      color: csSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: csBorderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            link: true,
            child: InkWell(
              onTap: () => openNews(context, article.url),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.newspaper_outlined,
                          size: 16,
                          color: newsStrong,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _meta(article),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: communityText(
                              12,
                              weight: FontWeight.w700,
                              color: newsStrong,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.open_in_new,
                          size: 14,
                          color: newsStrong,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      article.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: csHeading(16),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: TextButton.icon(
              onPressed: () => onShare(article),
              style: TextButton.styleFrom(
                foregroundColor: newsStrong,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: Text(
                'Bagikan ke feed',
                style: communityText(
                  13,
                  weight: FontWeight.w700,
                  color: newsStrong,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Daftar berita untuk dilampirkan ke postingan.
Future<NewsArticle?> showNewsPicker(BuildContext context, CommunityApi api) =>
    showModalBottomSheet<NewsArticle>(
      context: context,
      backgroundColor: csSurface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => CommunityTheme(
        child: SafeArea(child: _NewsPicker(api: api)),
      ),
    );

class _NewsPicker extends StatefulWidget {
  const _NewsPicker({required this.api});

  final CommunityApi api;

  @override
  State<_NewsPicker> createState() => _NewsPickerState();
}

class _NewsPickerState extends State<_NewsPicker> {
  late Future<List<NewsArticle>> _news = widget.api.fetchNews();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: FutureBuilder(
        future: _news,
        builder: (context, snapshot) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Center(child: Text('Pilih berita', style: csHeading(18))),
            const SizedBox(height: 8),
            ..._content(snapshot),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(AsyncSnapshot<List<NewsArticle>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: csBrand)),
        ),
      ];
    }
    final error = snapshot.error;
    if (error != null) {
      return [
        CommunityMessage(
          message: error is CommunityApiException
              ? error.message
              : 'Berita gagal dimuat.',
          onRetry: () => setState(() {
            _news = widget.api.fetchNews();
          }),
        ),
      ];
    }
    final articles = snapshot.data!;
    if (articles.isEmpty) {
      return const [CommunityMessage(message: 'Belum ada berita saat ini.')];
    }
    return [
      for (final article in articles)
        ListTile(
          title: Text(article.title, style: csHeading(15)),
          subtitle: Text(
            _meta(article),
            style: communityText(12, color: csMuted),
          ),
          onTap: () => Navigator.pop(context, article),
        ),
    ];
  }
}
