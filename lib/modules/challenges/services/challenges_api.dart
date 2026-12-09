import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/api_client.dart' show ApiException;
import '../models/challenge_models.dart';

/// HTTP client for the Eco-Challenges endpoints of the Django REST API.
///
/// Every method follows the same three steps:
/// 1. send the request, 2. check the status code with [_ensureSuccess],
/// 3. turn the JSON body into model objects.
/// Any failure is thrown as an [ApiException] with a message that is safe to
/// show to the user.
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

  // ----------------------------------------------------------------- reading

  /// All challenges, optionally filtered by [kategori] / [query] and ordered
  /// by [sort]. Public, so [token] is optional (it only adds `is_joined`).
  Future<List<ChallengeItem>> getChallenges({
    String? token,
    String kategori = '',
    String query = '',
    String sort = '',
  }) async {
    final params = <String, String>{
      if (kategori.isNotEmpty) 'kategori': kategori,
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (sort.isNotEmpty) 'sort': sort,
    };

    final response = await _send(
      client.get(
        _uri('challenges/', params.isEmpty ? null : params),
        headers: _headers(token),
      ),
    );
    _ensureSuccess(response, token: token);

    return _parse(
      () =>
          _decodeList(response)
              .whereType<Map<String, dynamic>>()
              .map(ChallengeItem.fromJson)
              .toList(),
    );
  }

  /// All badges. With a [token] the earned ones carry an `earned_at` date.
  Future<List<ChallengeBadge>> getBadges({String? token}) async {
    final response = await _send(
      client.get(_uri('challenges/badges/'), headers: _headers(token)),
    );
    _ensureSuccess(response, token: token);

    return _parse(
      () =>
          _decodeList(response)
              .whereType<Map<String, dynamic>>()
              .map(ChallengeBadge.fromJson)
              .toList(),
    );
  }

  /// Stats and the active challenge of the signed-in user.
  Future<UserChallengeProgress> getProgress(String token) async {
    final response = await _send(
      client.get(_uri('challenges/progress/'), headers: _headers(token)),
    );
    _ensureSuccess(response, token: token);

    return _parse(() => UserChallengeProgress.fromJson(_decodeMap(response)));
  }

  // ----------------------------------------------------------------- actions

  /// Joins a challenge. Returns the message to show the user.
  Future<String> joinChallenge(String id, String token) async {
    final body = await _post('challenges/$id/join/', token);
    return _messageOr(body, 'Berhasil mengikuti tantangan.');
  }

  /// Records today's check-in.
  Future<CheckInResult> checkInChallenge(String id, String token) async {
    final body = await _post('challenges/$id/checkin/', token);
    return _parse(() => CheckInResult.fromJson(body));
  }

  /// Leaves a challenge. Returns the message to show the user.
  Future<String> leaveChallenge(String id, String token) async {
    final body = await _post('challenges/$id/leave/', token);
    return _messageOr(body, 'Berhasil berhenti dari tantangan.');
  }

  /// The server's "message" text, or [fallback] when it is missing or not
  /// text. The action already succeeded, so this must never throw.
  String _messageOr(Map<String, dynamic> body, String fallback) {
    final message = body['message'];
    return message is String && message.isNotEmpty ? message : fallback;
  }

  Future<Map<String, dynamic>> _post(String path, String token) async {
    final response = await _send(
      client.post(_uri(path), headers: _headers(token)),
    );
    _ensureSuccess(response, token: token);
    return _decodeMap(response);
  }

  // ----------------------------------------------------------------- helpers

  Uri _uri(String path, [Map<String, String>? query]) =>
      _baseUrl.resolve(path).replace(queryParameters: query);

  Map<String, String> _headers(String? token) => {
    'Accept': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
  };

  /// Waits for the response, but turns a network problem or a timeout into an
  /// [ApiException] with a friendly message.
  Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on Exception {
      // ClientException, but also errors the HTTP client does not wrap on
      // mobile (e.g. a TLS HandshakeException behind a captive portal). No
      // dart:io import here, so the code still builds for web.
      throw const ApiException(
        'Koneksi gagal. Periksa internet dan coba lagi.',
      );
    }
  }

  /// Does nothing for a 2xx response, otherwise throws an [ApiException].
  void _ensureSuccess(http.Response response, {String? token}) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;

    if (status == 401 && token != null) {
      // The saved token is no longer valid.
      throw const ApiException('Sesi berakhir. Silakan masuk lagi.', 401);
    }
    if (status == 401 || status == 403) {
      throw ApiException(
        'Silakan masuk terlebih dahulu untuk mengakses fitur ini.',
        status,
      );
    }
    if (status >= 500 || status < 200) {
      throw const ApiException('Server sedang tidak tersedia. Coba lagi.');
    }
    // 4xx: the server explains the problem in "error" or "detail".
    throw ApiException(_errorMessage(response), status);
  }

  String _errorMessage(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map<String, dynamic>) {
        final error = data['error'] ?? data['detail'];
        if (error is String && error.isNotEmpty) return error;
      }
    } on FormatException {
      // Not JSON: fall through to the generic message.
    }
    return 'Permintaan gagal. Coba lagi.';
  }

  /// Runs [build] and turns a wrong JSON shape (e.g. a number where text was
  /// expected) into an [ApiException] instead of an unexpected crash.
  T _parse<T>(T Function() build) {
    try {
      return build();
    } on TypeError {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  /// A 204 response has no body, so it counts as an empty object.
  Map<String, dynamic> _decodeMap(http.Response response) {
    if (response.statusCode == 204) return {};
    final data = _decode(response);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Respons server tidak dapat dibaca.');
  }

  List<dynamic> _decodeList(http.Response response) {
    final data = _decode(response);
    if (data is List) return data;
    throw const ApiException('Respons server tidak dapat dibaca.');
  }

  dynamic _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }
}
