import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class HomeTip {
  const HomeTip({
    required this.id,
    required this.title,
    required this.description,
  });

  factory HomeTip.fromJson(Map<String, dynamic> json) {
    return HomeTip(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  final String id;
  final String title;
  final String description;
}

class HomeNews {
  const HomeNews({
    required this.title,
    required this.source,
    required this.url,
    required this.timeStr,
  });

  factory HomeNews.fromJson(Map<String, dynamic> json) {
    return HomeNews(
      title: json['title'] as String? ?? '',
      source: json['source'] as String? ?? '',
      url: json['url'] as String? ?? '',
      timeStr: json['time_str'] as String? ?? '',
    );
  }

  final String title;
  final String source;
  final String url;
  final String timeStr;
}

class HomeData {
  const HomeData({
    required this.weeklyEmissions,
    required this.tip,
    required this.news,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final rawEmissions = json['weekly_emissions'];
    final emissions = rawEmissions is num
        ? rawEmissions.toDouble()
        : double.tryParse(rawEmissions?.toString() ?? '') ?? 0.0;
    final rawTip = json['tip'];
    final rawNews = json['news'];

    return HomeData(
      weeklyEmissions: emissions,
      tip: rawTip is Map<String, dynamic> ? HomeTip.fromJson(rawTip) : null,
      news: rawNews is List
          ? [
              for (final item in rawNews)
                if (item is Map<String, dynamic>) HomeNews.fromJson(item),
            ]
          : const [],
    );
  }

  final double weeklyEmissions;
  final HomeTip? tip;
  final List<HomeNews> news;
}

class BerandaApi {
  BerandaApi(this.client);

  final http.Client client;

  static final _baseUrl = Uri.parse(
    const String.fromEnvironment(
      'CARBON_SENSE_API_URL',
      defaultValue:
          'https://faishal-falih-carbon-sense.pws.cs.ui.ac.id/api/v1/',
    ),
  );

  Future<HomeData> fetchHome({String? token}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }

    try {
      final response = await client
          .get(_baseUrl.resolve('home/'), headers: headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BerandaApiException(
          'Gagal memuat beranda (HTTP ${response.statusCode}).',
        );
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) throw const FormatException();
      return HomeData.fromJson(data);
    } on http.ClientException {
      throw const BerandaApiException(
        'Koneksi gagal. Periksa internet dan coba lagi.',
      );
    } on TimeoutException {
      throw const BerandaApiException(
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on FormatException {
      throw const BerandaApiException('Respons server tidak dapat dibaca.');
    }
  }
}

class BerandaApiException implements Exception {
  const BerandaApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
