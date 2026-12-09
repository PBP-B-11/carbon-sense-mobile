import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../utils/format.dart';
import '../utils/theme.dart';

/// Menanyakan "Hapus aktivitas ini?". Mengembalikan `true` jika pengguna
/// memilih Hapus, `false` jika Batal atau dialog ditutup.
Future<bool> confirmDeleteActivity(
  BuildContext context,
  Activity activity,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(activity: activity),
    ) ??
    false;

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final title = activity.type.describe(activity.quantity);

    return Dialog(
      backgroundColor: trackerPaper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: trackerInk, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Figtree', color: trackerInk),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFF6D6D1),
                foregroundColor: trackerDanger,
                child: Icon(Icons.delete_outline),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text('Hapus aktivitas ini?', style: trackerHeading(22)),
              ),
              const SizedBox(height: 10),
              Text(
                '"$title" pada ${formatShortDate(activity.date)} '
                '(${formatKg(activity.emissionKg)} kg CO₂e) akan dihapus dari '
                'riwayat dan total emisimu.',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: 'Batal',
                      color: trackerInk,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DialogButton(
                      label: 'Hapus',
                      color: trackerDanger,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(46),
      foregroundColor: color,
      side: BorderSide(color: color, width: 2),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontFamily: 'Figtree',
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
