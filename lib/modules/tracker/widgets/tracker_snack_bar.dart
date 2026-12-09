import 'package:flutter/material.dart';

import '../../shared/cs_snack_bar.dart';

/// Snackbar Tracker dengan tombol "Urungkan" opsional. Tampilannya sama dengan
/// snackbar semua modul (lihat [csSnackBar]).
SnackBar trackerSnackBar({
  required String title,
  String? detail,
  VoidCallback? onUndo,
}) => csSnackBar(
  title: title,
  detail: detail,
  actionLabel: 'Urungkan',
  onAction: onUndo,
);
