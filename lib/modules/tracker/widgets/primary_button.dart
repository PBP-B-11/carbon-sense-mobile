import 'package:flutter/material.dart';

import '../utils/theme.dart';

/// Tombol utama hijau bergaris tinta dengan bayangan padat di bawahnya.
class TrackerPrimaryButton extends StatelessWidget {
  const TrackerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;

  /// `null` membuat tombol nonaktif.
  final VoidCallback? onPressed;
  final IconData? icon;

  /// `true` agar tombol selebar induknya.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: enabled
            ? const [BoxShadow(color: trackerInk, offset: Offset(0, 4))]
            : null,
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? null : Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Figtree',
            fontWeight: FontWeight.w700,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: trackerGreen,
          foregroundColor: Colors.white,
          minimumSize: Size(expand ? double.infinity : 0, 49),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          side: BorderSide(color: enabled ? trackerInk : trackerLine, width: 2),
        ),
      ),
    );
  }
}
