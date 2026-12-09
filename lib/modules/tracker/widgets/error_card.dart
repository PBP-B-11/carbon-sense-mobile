import 'package:flutter/material.dart';

import '../utils/theme.dart';
import 'tracker_card.dart';

/// Kartu galat dengan tombol "Coba lagi", misalnya saat server tidak terjangkau.
class TrackerErrorCard extends StatelessWidget {
  const TrackerErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;

  /// `null` menonaktifkan "Coba lagi", misalnya saat sedang memuat.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => TrackerCard(
    border: trackerDangerLine,
    child: Row(
      children: [
        const Icon(Icons.cloud_off_outlined, color: trackerDanger),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(height: 1.4))),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: trackerBrand,
            textStyle: const TextStyle(
              fontFamily: 'Figtree',
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Coba lagi'),
        ),
      ],
    ),
  );
}
