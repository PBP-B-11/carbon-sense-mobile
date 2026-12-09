import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import 'community_style.dart';

enum OwnerAction { edit, delete }

/// Menu untuk milik sendiri. [noun] misalnya "postingan" atau "komentar".
Future<OwnerAction?> showOwnerMenu(BuildContext context, String noun) =>
    showModalBottomSheet<OwnerAction>(
      context: context,
      backgroundColor: csSurface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${noun[0].toUpperCase()}${noun.substring(1)}mu',
              style: csHeading(18),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: csInk),
              title: Text('Edit $noun', style: communityText(15)),
              onTap: () => Navigator.pop(context, OwnerAction.edit),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: csDanger),
              title: Text(
                'Hapus $noun',
                style: communityText(15, color: csDanger),
              ),
              onTap: () => Navigator.pop(context, OwnerAction.delete),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// Dialog konfirmasi untuk tindakan yang membuang data.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => CommunityTheme(
      child: AlertDialog(
        backgroundColor: csSurface,
        title: Text(title, style: csHeading(20)),
        content: Text(message, style: communityText(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: csInk),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: csDanger),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
  return confirmed == true;
}
