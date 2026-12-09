import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';

/// Invitation text copied when the user shares a challenge.
String challengeInviteText(ChallengeItem item) =>
    'Ikut tantangan "${item.title}" (+${item.points} poin) di Carbon Sense!';

/// Copies the invitation for [item] and confirms it with a snackbar.
Future<void> copyChallengeInvite(
  BuildContext context,
  ChallengeItem item,
) async {
  await Clipboard.setData(ClipboardData(text: challengeInviteText(item)));
  if (context.mounted) {
    showCsSnackBar(context, title: 'Ajakan disalin ke clipboard.');
  }
}

/// Bottom sheet opened by a long press on a challenge tile: join (when
/// [canJoin]), open the detail page, or share.
Future<void> showChallengeQuickActions(
  BuildContext context, {
  required ChallengeItem item,
  required bool canJoin,
  required VoidCallback onJoin,
  required VoidCallback onOpenDetail,
}) {
  unawaited(HapticFeedback.mediumImpact());
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: csSurface,
    showDragHandle: true,
    // Lets the sheet grow past the default 9/16 height on small screens.
    isScrollControlled: true,
    builder: (sheetContext) {
      void choose(VoidCallback action) {
        Navigator.of(sheetContext).pop();
        action();
      }

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(item.title, style: csHeading(18)),
              ),
              if (canJoin && !item.isJoined)
                _QuickAction(
                  icon: Icons.add_task,
                  label: 'Ikuti',
                  onTap: () => choose(onJoin),
                ),
              _QuickAction(
                icon: Icons.info_outline,
                label: 'Lihat detail',
                onTap: () => choose(onOpenDetail),
              ),
              _QuickAction(
                icon: Icons.ios_share,
                label: 'Bagikan',
                onTap: () => choose(() => copyChallengeInvite(context, item)),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon, color: csInk),
      title: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, color: csInk),
      ),
      onTap: onTap,
    );
  }
}
