import 'package:flutter/material.dart';

import '../../models/emission_level.dart';
import '../../utils/format.dart';
import '../../utils/theme.dart';
import '../emission_badge.dart';

/// Kotak "Perkiraan emisi" yang diperbarui saat isian berubah.
///
/// Menampilkan salah satu dari empat keadaan: sedang menghitung, galat,
/// hasil perkiraan, atau ajakan mengisi jumlah.
class EstimateBox extends StatelessWidget {
  const EstimateBox({
    super.key,
    required this.estimate,
    required this.estimating,
    required this.error,
  });

  /// Perkiraan dalam kg CO₂e, atau `null` jika belum ada.
  final double? estimate;
  final bool estimating;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final estimate = this.estimate;
    final showBadge = estimate != null && !estimating;

    return Semantics(
      container: true,
      // Pembaca layar membacakan perkiraan baru tanpa perlu fokus ke sini.
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
        decoration: BoxDecoration(
          color: error == null
              ? const Color(0xFFDCEBD6)
              : const Color(0xFFF8E1DD),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perkiraan emisi',
                    style: TextStyle(fontSize: 11, color: trackerMuted),
                  ),
                  const SizedBox(height: 4),
                  _content(),
                ],
              ),
            ),
            if (showBadge) ...[
              const SizedBox(width: 8),
              EmissionBadge(EmissionLevel.of(estimate)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _content() {
    if (estimating) {
      return const Row(
        children: [
          SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: trackerGreen,
            ),
          ),
          SizedBox(width: 8),
          Text('Menghitung…', style: TextStyle(fontSize: 14)),
        ],
      );
    }
    if (error case final error?) {
      return Text(
        error,
        style: const TextStyle(fontSize: 13, height: 1.4, color: trackerDanger),
      );
    }
    if (estimate case final estimate?) {
      return Text('${formatKg(estimate)} kg CO₂e', style: trackerHeading(20));
    }
    return const Text(
      'Isi jumlah untuk melihat perkiraan.',
      style: TextStyle(fontSize: 13, color: trackerMuted),
    );
  }
}
