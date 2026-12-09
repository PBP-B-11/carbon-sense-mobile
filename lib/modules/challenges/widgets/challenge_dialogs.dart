import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Shows [message] in a floating dark-green snack bar, replacing any older
/// one. It has the same look as the Tracker's: a round icon, then the text.
/// Pass [isError] for failures so the icon is a red "!" instead of a check.
void showChallengeSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1A3F2A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 5),
        content: Row(
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: isError ? csDanger : csLichen,
              foregroundColor: isError ? csSurface : csInk,
              child: Icon(
                isError ? Icons.priority_high : Icons.check,
                size: 15,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: csSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Asks the user to confirm leaving a challenge. Returns true only when they
/// press "Berhenti".
Future<bool> confirmLeaveChallenge(BuildContext context, String title) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Berhenti dari tantangan?'),
      content: Text('Progres harianmu untuk "$title" akan dihentikan.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(backgroundColor: csDanger),
          child: const Text('Berhenti'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
