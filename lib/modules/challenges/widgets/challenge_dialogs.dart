import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Shows [message] in a snack bar at the bottom, replacing any older one.
void showChallengeSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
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
