import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modules/shared/auth_session.dart';

/// Klien HTTP bersama untuk web service Django REST Framework.
///
/// Token dari [AuthSession] dikirim otomatis. Jika server menolak token
/// dengan `401`, sesi dihapus agar semua modul kembali ke kondisi belum masuk.
class ApiClient {
  ApiClient(this.client);

  final http.Client client;

  static final baseUrl = Uri.parse(
    const String.fromEnvironment(
      'CARBON_SENSE_API_URL',
      defaultValue:
          'https://faishal-falih-carbon-sense.pws.cs.ui.ac.id/api/v1/',
    ),
  );

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final token = AuthSession.token.value;
    final uri = baseUrl.resolve(path).replace(queryParameters: query);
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
      if (response.statusCode == 204) return {};
      if (response.statusCode == 401) {
        if (token != null && AuthSession.token.value == token) {
          await AuthSession.set(null);
        }
        throw const ApiException('Sesi berakhir. Silakan masuk lagi.', 401);
      }
      if (response.statusCode == 429) {
        throw const ApiException(
          'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
          429,
        );
      }
      if (response.statusCode >= 500 || response.statusCode < 200) {
        throw const ApiException('Server sedang tidak tersedia. Coba lagi.');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode >= 300) {
        final messages = data.values
            .expand<Object?>((value) => value is List ? value : [value])
            .whereType<String>()
            .join('\n');
        throw ApiException(
          messages.isEmpty ? 'Permintaan gagal. Coba lagi.' : messages,
          response.statusCode,
          data,
        );
      }
      return data;
    } on http.ClientException {
      throw const ApiException(
        'Koneksi gagal. Periksa internet dan coba lagi.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode, this.fields = const {}]);

  final String message;
  final int? statusCode;

  /// Isi respons galat dari server, misalnya pesan validasi per field.
  final Map<String, dynamic> fields;

  /// Pesan validasi pertama untuk [field], jika ada.
  String? fieldError(String field) => switch (fields[field]) {
    [final String first, ...] => first,
    final String message => message,
    _ => null,
  };

  @override
  String toString() => message;
}
