import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/community_models.dart';

class CommunityApi {
  CommunityApi(this.client);

  final http.Client client;

  static final _baseUrl = Uri.parse(
    const String.fromEnvironment(
      'CARBON_SENSE_API_URL',
      defaultValue:
          'https://faishal-falih-carbon-sense.pws.cs.ui.ac.id/api/v1/',
    ),
  );

  Future<CommunityPage<CommunityPost>> fetchPosts({
    int page = 1,
    PostCategory? category,
    String query = '',
    String? token,
  }) async {
    final data = await _request(
      'GET',
      'community/posts/',
      token: token,
      query: {
        'page': '$page',
        if (category != null) 'category': category.name,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return _parsePage(data, CommunityPost.fromJson);
  }

  Future<CommunityPost> fetchPost(String id, {String? token}) async {
    final data = await _request('GET', 'community/posts/$id/', token: token);
    return _parse(() => CommunityPost.fromJson(data));
  }

  Future<CommunityPost> createPost({
    required PostCategory category,
    required String content,
    required String token,
  }) async {
    final data = await _request(
      'POST',
      'community/posts/',
      token: token,
      body: {'category': category.name, 'content': content},
    );
    return _parse(() => CommunityPost.fromJson(data));
  }

  Future<CommunityPost> updatePost(
    String id, {
    required PostCategory category,
    required String content,
    required String token,
  }) async {
    final data = await _request(
      'PUT',
      'community/posts/$id/',
      token: token,
      body: {'category': category.name, 'content': content},
    );
    return _parse(() => CommunityPost.fromJson(data));
  }

  Future<void> deletePost(String id, {required String token}) async {
    await _request('DELETE', 'community/posts/$id/', token: token);
  }

  Future<({bool isLiked, int likeCount})> setLike(
    String postId, {
    required bool liked,
    required String token,
  }) async {
    final data = await _request(
      liked ? 'PUT' : 'DELETE',
      'community/posts/$postId/like/',
      token: token,
    );
    return _parse(
      () => (isLiked: data['liked'] as bool, likeCount: data['count'] as int),
    );
  }

  /// Membalik status suka secara optimistis: [onChanged] dipanggil dengan
  /// tebakan lebih dulu, lalu dengan jawaban server, atau nilai semula jika
  /// gagal. Mengembalikan error-nya jika gagal.
  Future<CommunityApiException?> toggleLike(
    CommunityPost post, {
    required String token,
    required void Function(bool isLiked, int likeCount) onChanged,
  }) async {
    final liked = !post.isLiked;
    onChanged(liked, post.likeCount + (liked ? 1 : -1));
    try {
      final result = await setLike(post.id, liked: liked, token: token);
      onChanged(result.isLiked, result.likeCount);
      return null;
    } on CommunityApiException catch (error) {
      onChanged(post.isLiked, post.likeCount);
      return error;
    }
  }

  /// Komentar diurutkan server dari yang terbaru.
  Future<CommunityPage<CommunityComment>> fetchComments(
    String postId, {
    int page = 1,
    String? token,
  }) async {
    final data = await _request(
      'GET',
      'community/posts/$postId/comments/',
      token: token,
      query: {'page': '$page'},
    );
    return _parsePage(data, CommunityComment.fromJson);
  }

  Future<CommunityComment> createComment(
    String postId, {
    required String content,
    required String token,
  }) async {
    final data = await _request(
      'POST',
      'community/posts/$postId/comments/',
      token: token,
      body: {'content': content},
    );
    return _parse(() => CommunityComment.fromJson(data));
  }

  Future<CommunityComment> updateComment(
    int id, {
    required String content,
    required String token,
  }) async {
    final data = await _request(
      'PUT',
      'community/comments/$id/',
      token: token,
      body: {'content': content},
    );
    return _parse(() => CommunityComment.fromJson(data));
  }

  Future<void> deleteComment(int id, {required String token}) async {
    await _request('DELETE', 'community/comments/$id/', token: token);
  }

  Future<List<NewsArticle>> fetchNews() async {
    final data = await _request('GET', 'community/news/');
    return _parse(
      () => [
        for (final item in data['results'] as List)
          NewsArticle.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<CommunityPost> shareNews({
    required String url,
    String content = '',
    required String token,
  }) async {
    final data = await _request(
      'POST',
      'community/news/share/',
      token: token,
      body: {'url': url, 'content': content},
    );
    return _parse(() => CommunityPost.fromJson(data));
  }

  /// Dipakai untuk mengenali postingan dan komentar milik pengguna sendiri.
  Future<String> fetchUsername(String token) async {
    final data = await _request('GET', 'profile/', token: token);
    return _parse(() => data['username'] as String);
  }

  CommunityPage<T> _parsePage<T>(
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>) fromJson,
  ) => _parse(
    () => CommunityPage(
      items: [
        for (final item in data['results'] as List)
          fromJson(item as Map<String, dynamic>),
      ],
      // URL `next` dari server memakai http, jadi nomor halaman diatur klien.
      hasNext: data['next'] != null,
    ),
  );

  /// Mengubah JSON yang bentuknya tidak sesuai menjadi [CommunityApiException].
  T _parse<T>(T Function() build) {
    try {
      return build();
    } on TypeError {
      throw const CommunityApiException(_unreadable);
    } on ArgumentError {
      throw const CommunityApiException(_unreadable);
    } on FormatException {
      throw const CommunityApiException(_unreadable);
    }
  }

  static const _unreadable = 'Respons server tidak dapat dibaca.';

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object>? body,
    Map<String, String>? query,
  }) async {
    final uri = _baseUrl.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      final status = response.statusCode;
      if (status == 204) return {};
      if (status == 401) {
        throw CommunityApiException(
          token == null
              ? 'Silakan masuk terlebih dahulu.'
              : 'Sesi berakhir. Silakan masuk lagi.',
          status,
        );
      }
      if (status == 404) {
        throw CommunityApiException('Data tidak ditemukan.', status);
      }
      if (status == 429) {
        final wait = int.tryParse(response.headers['retry-after'] ?? '');
        throw CommunityApiException(
          wait == null
              ? 'Terlalu cepat. Tunggu sebentar lalu coba lagi.'
              : 'Tunggu $wait detik sebelum mencoba lagi.',
          status,
        );
      }
      if (status >= 500 || status < 200 || (status >= 300 && status < 400)) {
        throw CommunityApiException(
          'Server sedang tidak tersedia. Coba lagi.',
          status,
        );
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (status >= 400) {
        // Error validasi DRF berbentuk {"field": ["pesan"]}.
        final messages = data is Map<String, dynamic>
            ? data.values
                  .expand<Object?>((value) => value is List ? value : [value])
                  .whereType<String>()
                  .join('\n')
            : '';
        throw CommunityApiException(
          messages.isEmpty ? 'Permintaan gagal. Coba lagi.' : messages,
          status,
        );
      }
      if (data is! Map<String, dynamic>) throw const FormatException();
      return data;
    } on http.ClientException {
      throw const CommunityApiException(
        'Koneksi gagal. Periksa internet dan coba lagi.',
      );
    } on TimeoutException {
      throw const CommunityApiException(
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on FormatException {
      throw const CommunityApiException(_unreadable);
    }
  }
}

class CommunityApiException implements Exception {
  const CommunityApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;
}
