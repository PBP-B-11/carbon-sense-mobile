import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'challenges_models.dart';

class ChallengesApi {
  ChallengesApi(this.client);

  final http.Client client;

  static final _baseUrl = Uri.parse(
    const String.fromEnvironment(
      'CARBON_SENSE_API_URL',
      defaultValue:
          'https://faishal-falih-carbon-sense.pws.cs.ui.ac.id/api/v1/',
    ),
  );

  Future<List<ChallengeItem>> fetchChallenges({
    String? token,
    String kategori = '',
    String query = '',
    String sort = '',
  }) async {
    final params = <String, String>{};
    if (kategori.isNotEmpty) params['kategori'] = kategori;
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (sort.isNotEmpty) params['sort'] = sort;

    final data = await _request(
      'GET',
      'challenges/',
      token: token,
      query: params.isEmpty ? null : params,
    );
    if (data is! List) throw const FormatException();
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ChallengeItem.fromJson(item),
    ];
  }

  Future<ChallengeItem> fetchChallengeDetail(
    String id, {
    String? token,
  }) async {
    final data = await _request('GET', 'challenges/$id/', token: token);
    if (data is! Map<String, dynamic>) throw const FormatException();
    return ChallengeItem.fromJson(data);
  }

  Future<UserChallengeProgress> fetchProgress(String token) async {
    final data = await _request('GET', 'challenges/progress/', token: token);
    if (data is! Map<String, dynamic>) throw const FormatException();
    return UserChallengeProgress.fromJson(data);
  }

  Future<List<ChallengeBadge>> fetchBadges({String? token}) async {
    final data = await _request('GET', 'challenges/badges/', token: token);
    if (data is! List) throw const FormatException();
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ChallengeBadge.fromJson(item),
    ];
  }

  Future<String> joinChallenge(String id, String token) async {
    final data = await _request('POST', 'challenges/$id/join/', token: token);
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data['message'] as String? ?? 'Berhasil mengikuti tantangan.';
  }

  Future<CheckInResult> checkInChallenge(String id, String token) async {
    final data = await _request(
      'POST',
      'challenges/$id/checkin/',
      token: token,
    );
    if (data is! Map<String, dynamic>) throw const FormatException();
    return CheckInResult.fromJson(data);
  }

  Future<String> leaveChallenge(String id, String token) async {
    final data = await _request('POST', 'challenges/$id/leave/', token: token);
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data['message'] as String? ?? 'Berhasil berhenti dari tantangan.';
  }

  Future<dynamic> _request(
    String method,
    String path, {
    String? token,
    Map<String, String>? query,
  }) async {
    final uri = _baseUrl.resolve(path).replace(queryParameters: query);
    final req = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      req.headers['Authorization'] = 'Token $token';
    }

    try {
      final response = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 204) return <String, dynamic>{};
      if (response.statusCode == 401 || response.statusCode == 403) {
        if (token != null && response.statusCode == 401) {
          throw const ChallengesApiException(
            'Sesi berakhir. Silakan masuk lagi.',
            401,
          );
        }
        throw ChallengesApiException(
          'Silakan masuk terlebih dahulu untuk mengakses fitur ini.',
          response.statusCode,
        );
      }
      if (response.statusCode >= 500 || response.statusCode < 200) {
        throw const ChallengesApiException(
          'Server sedang tidak tersedia. Coba lagi.',
        );
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 300) {
        String message = 'Permintaan gagal. Coba lagi.';
        if (data is Map<String, dynamic>) {
          final error = data['error'] ?? data['detail'];
          if (error is String && error.isNotEmpty) {
            message = error;
          }
        }
        throw ChallengesApiException(message, response.statusCode);
      }
      return data;
    } on http.ClientException {
      throw const ChallengesApiException(
        'Koneksi gagal. Periksa internet dan coba lagi.',
      );
    } on TimeoutException {
      throw const ChallengesApiException(
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on FormatException {
      throw const ChallengesApiException('Respons server tidak dapat dibaca.');
    }
  }
}

class ChallengesApiException implements Exception {
  const ChallengesApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;
}
