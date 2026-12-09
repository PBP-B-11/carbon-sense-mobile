import 'package:flutter/material.dart';

import '../../utils/theme.dart';
import '../primary_button.dart';
import '../tracker_card.dart';

/// Ajakan masuk untuk pengguna yang belum login.
class TrackerSignedOutCard extends StatelessWidget {
  const TrackerSignedOutCard({super.key, required this.onSignIn});

  /// Membuka tab Profil, tempat pengguna masuk.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) => TrackerCard(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
    radius: const BorderRadius.only(
      topLeft: Radius.circular(24),
      topRight: Radius.circular(48),
      bottomRight: Radius.circular(34),
      bottomLeft: Radius.circular(38),
    ),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: trackerMint,
          foregroundColor: trackerGreen,
          child: Icon(Icons.eco_outlined),
        ),
        const SizedBox(height: 14),
        Text(
          'Masuk untuk mulai mencatat',
          textAlign: TextAlign.center,
          style: trackerHeading(22),
        ),
        const SizedBox(height: 8),
        const Text(
          'Masuk melalui tab Profil untuk mencatat perjalanan, pemakaian '
          'listrik, atau makananmu dan melihat jejak karbonmu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: trackerMuted, height: 1.5),
        ),
        const SizedBox(height: 18),
        TrackerPrimaryButton(
          label: 'Masuk',
          icon: Icons.login,
          onPressed: onSignIn,
        ),
      ],
    ),
  );
}
