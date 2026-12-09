import 'package:flutter/material.dart';

import '../utils/theme.dart';

/// Snackbar hijau tua dengan ikon centang dan tombol "Urungkan" opsional.
SnackBar trackerSnackBar({
  required String title,
  String? detail,
  VoidCallback? onUndo,
}) => SnackBar(
  behavior: SnackBarBehavior.floating,
  backgroundColor: trackerForest,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  // Tetap hilang sendiri walau ada tombol Urungkan.
  persist: false,
  duration: const Duration(seconds: 5),
  content: Row(
    children: [
      const CircleAvatar(
        radius: 11,
        backgroundColor: trackerLime,
        foregroundColor: trackerInk,
        child: Icon(Icons.check, size: 15),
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
                color: trackerPaper,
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
  action: onUndo == null
      ? null
      : SnackBarAction(
          label: 'Urungkan',
          textColor: trackerLime,
          onPressed: onUndo,
        ),
);
