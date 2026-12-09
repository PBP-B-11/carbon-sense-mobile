import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/cs_snack_bar.dart';

/// Membuka tautan di luar aplikasi. Bisa diganti saat tes.
@visibleForTesting
Future<bool> Function(Uri url) launchNewsUrl = (url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// Membuka artikel di browser.
Future<void> openNews(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final uri = Uri.tryParse(url);
  var opened = false;
  // Hanya tautan web; skema lain tidak boleh dijalankan dari data server.
  if (uri != null && (uri.isScheme('https') || uri.isScheme('http'))) {
    try {
      opened = await launchNewsUrl(uri);
    } on PlatformException {
      // Ditangani sama seperti gagal membuka.
    }
  }
  if (!opened) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        csSnackBar(title: 'Berita tidak bisa dibuka.', isError: true),
      );
  }
}
