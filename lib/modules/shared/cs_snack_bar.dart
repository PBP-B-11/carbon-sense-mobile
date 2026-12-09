import 'package:flutter/material.dart';

import 'cs_theme.dart';

/// Snackbar yang sama untuk semua modul (gayanya diambil dari Tracker):
/// kotak hijau tua melayang, lingkaran ikon di kiri, lalu teks.
///
/// - [title] teks utama (tebal), [detail] baris kecil di bawahnya.
/// - [isError] mengganti centang hijau dengan tanda seru merah.
/// - [isInfo] mengganti centang dengan ikon info, untuk pesan yang bukan
///   hasil aksi dan bukan kegagalan (misalnya ajakan masuk).
/// - [actionLabel] dan [onAction] menambah tombol di kanan, misalnya "Urungkan".
/// - [bottomOffset] mengangkat snackbar, untuk layar yang punya kolom ketik
///   atau bar lain di dasar body (bukan di `bottomNavigationBar`).
SnackBar csSnackBar({
  required String title,
  String? detail,
  bool isError = false,
  bool isInfo = false,
  String? actionLabel,
  VoidCallback? onAction,
  double bottomOffset = 0,
}) => SnackBar(
  behavior: SnackBarBehavior.floating,
  // Tanpa margin, Flutter memakai jarak bawaan snackbar melayang.
  margin: bottomOffset > 0
      ? EdgeInsets.fromLTRB(15, 5, 15, 10 + bottomOffset)
      : null,
  backgroundColor: csForest,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  // Tetap hilang sendiri walau ada tombol aksi.
  persist: false,
  duration: const Duration(seconds: 5),
  content: Row(
    children: [
      CircleAvatar(
        radius: 11,
        backgroundColor: isError ? csDanger : csLichen,
        foregroundColor: isError ? csSurface : csInk,
        child: Icon(
          isError
              ? Icons.priority_high
              : isInfo
              ? Icons.info_outline
              : Icons.check,
          size: 15,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Figtree',
                fontWeight: FontWeight.w700,
                color: csSurface,
              ),
            ),
            if (detail != null)
              Text(
                detail,
                style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 12,
                  color: Color(0xFFD9E5D2),
                ),
              ),
          ],
        ),
      ),
    ],
  ),
  action: actionLabel == null || onAction == null
      ? null
      : SnackBarAction(
          label: actionLabel,
          textColor: csLichen,
          onPressed: onAction,
        ),
);

/// Menampilkan [csSnackBar] dan menutup yang lama. Hasilnya bisa ditunggu
/// lewat `closed`, misalnya untuk menunda penghapusan sampai "Urungkan"
/// tidak lagi bisa ditekan.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showCsSnackBar(
  BuildContext context, {
  required String title,
  String? detail,
  bool isError = false,
  bool isInfo = false,
  String? actionLabel,
  VoidCallback? onAction,
  double bottomOffset = 0,
}) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger.showSnackBar(
    csSnackBar(
      title: title,
      detail: detail,
      isError: isError,
      isInfo: isInfo,
      actionLabel: actionLabel,
      onAction: onAction,
      bottomOffset: bottomOffset,
    ),
  );
}
