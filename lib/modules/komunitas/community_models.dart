/// Kategori postingan. Kategori `berita` hanya bisa dibuat lewat bagikan berita.
enum PostCategory {
  tips('Tips'),
  diskusi('Diskusi'),
  berita('Berita');

  const PostCategory(this.label);

  final String label;
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.author,
    required this.category,
    required this.content,
    required this.newsTitle,
    required this.newsSource,
    required this.newsUrl,
    required this.newsSnippet,
    required this.createdAt,
    required this.updatedAt,
    required this.likeCount,
    required this.commentCount,
    required this.isLiked,
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) => CommunityPost(
    id: json['id'] as String,
    author: json['author'] as String,
    category: PostCategory.values.byName(json['category'] as String),
    content: json['content'] as String,
    newsTitle: json['news_title'] as String,
    newsSource: json['news_source'] as String,
    newsUrl: json['news_url'] as String,
    newsSnippet: json['news_snippet'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    likeCount: json['like_count'] as int,
    commentCount: json['comment_count'] as int,
    isLiked: json['is_liked'] as bool,
  );

  final String id;
  final String author;
  final PostCategory category;
  final String content;
  final String newsTitle;
  final String newsSource;
  final String newsUrl;
  final String newsSnippet;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int likeCount;
  final int commentCount;
  final bool isLiked;

  bool get hasNews => newsTitle.isNotEmpty;

  /// Saat dibuat pun kedua waktunya berselisih sepersekian detik.
  bool get isEdited =>
      updatedAt.difference(createdAt) > const Duration(seconds: 1);

  CommunityPost copyWith({bool? isLiked, int? likeCount, int? commentCount}) =>
      CommunityPost(
        id: id,
        author: author,
        category: category,
        content: content,
        newsTitle: newsTitle,
        newsSource: newsSource,
        newsUrl: newsUrl,
        newsSnippet: newsSnippet,
        createdAt: createdAt,
        updatedAt: updatedAt,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount ?? this.commentCount,
        isLiked: isLiked ?? this.isLiked,
      );
}

class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.postId,
    required this.author,
    required this.content,
    required this.createdAt,
    this.editedAt,
  });

  factory CommunityComment.fromJson(Map<String, dynamic> json) =>
      CommunityComment(
        id: json['id'] as int,
        postId: json['post'] as String,
        author: json['author'] as String,
        content: json['content'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        editedAt: DateTime.tryParse(json['edited_at'] as String? ?? ''),
      );

  final int id;
  final String postId;
  final String author;
  final String content;
  final DateTime createdAt;

  /// `null` jika belum pernah diedit, atau server belum mengirim `edited_at`.
  final DateTime? editedAt;

  bool get isEdited => editedAt != null;
}

class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.snippet,
    required this.url,
    required this.source,
    required this.publishedAt,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) => NewsArticle(
    title: json['title'] as String,
    snippet: json['snippet'] as String,
    url: json['url'] as String,
    source: json['source'] as String,
    publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
  );

  final String title;
  final String snippet;
  final String url;
  final String source;
  final DateTime? publishedAt;
}

/// Satu halaman hasil dari endpoint berhalaman.
class CommunityPage<T> {
  const CommunityPage({required this.items, required this.hasNext});

  final List<T> items;
  final bool hasNext;
}
