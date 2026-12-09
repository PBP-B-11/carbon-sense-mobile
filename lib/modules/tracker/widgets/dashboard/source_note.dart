import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Catatan sumber data di bawah dashboard.
class TrackerSourceNote extends StatelessWidget {
  const TrackerSourceNote({super.key});

  @override
  Widget build(BuildContext context) => const Text(
    'Faktor emisi dari Climatiq. Daging memakai faktor CONCITO/2-0 LCA '
    '(Big Climate Database). Semua angka adalah perkiraan, bukan '
    'pengukuran langsung.',
    style: TextStyle(fontSize: 11, height: 1.5, color: trackerMuted),
  );
}
