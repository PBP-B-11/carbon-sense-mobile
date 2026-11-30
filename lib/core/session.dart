import 'package:flutter/foundation.dart';

/// Sesi login yang dibagikan antar modul.
///
/// Modul Profil mengisi token setelah masuk dan menghapusnya saat keluar.
/// Modul lain membaca [token] untuk request terautentikasi dan mendengarkan
/// perubahannya agar tampilan ikut berganti saat pengguna masuk atau keluar.
// shortcut: sesi bertahan selama aplikasi terbuka, gunakan penyimpanan aman untuk sesi lintas peluncuran.
abstract final class AppSession {
  static final token = ValueNotifier<String?>(null);

  static bool get isSignedIn => token.value != null;
}
