import 'package:flutter/material.dart';

import '../../shared/cs_snack_bar.dart';
import '../state/challenges_controller.dart';

/// Shown when a guest tries an action that needs an account.
const challengeSignInPrompt = 'Silakan masuk di tab Profil terlebih dahulu.';

/// Runs one controller action and shows its result as a snackbar.
///
/// The success message is shown through `onMessage` the moment the server
/// answers; afterwards only problems are shown here. [signInAsInfo] shows the
/// sign-in prompt in the neutral info style instead of the default one.
/// Nothing is shown once [context] is no longer mounted.
Future<ActionOutcome> runChallengeAction(
  BuildContext context,
  Future<ActionOutcome> Function(void Function(String message) onMessage) run, {
  bool signInAsInfo = false,
}) async {
  final outcome = await run((message) {
    if (context.mounted) showCsSnackBar(context, title: message);
  });
  if (!context.mounted) return outcome;
  switch (outcome.status) {
    case ActionStatus.signInRequired:
      showCsSnackBar(
        context,
        title: challengeSignInPrompt,
        isInfo: signInAsInfo,
      );
    case ActionStatus.failed:
      showCsSnackBar(context, title: outcome.message, isError: true);
    case ActionStatus.done || ActionStatus.ignored:
      break;
  }
  return outcome;
}
