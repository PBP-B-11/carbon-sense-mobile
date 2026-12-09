import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../models/activity.dart';
import '../../utils/format.dart';
import '../../utils/theme.dart';
import '../activity_tile.dart';
import '../tracker_card.dart';

/// Satu hari di riwayat: judul hari dengan total emisinya, lalu kartu berisi
/// aktivitas hari itu. Tiap baris bisa diketuk atau digeser untuk dihapus.
class HistoryDayGroup extends StatelessWidget {
  const HistoryDayGroup({
    super.key,
    required this.heading,
    required this.activities,
    required this.onTap,
    required this.confirmDelete,
    required this.onDelete,
  });

  /// Misalnya "Hari ini · 7 Des".
  final String heading;
  final List<Activity> activities;
  final ValueChanged<Activity> onTap;

  /// Menampilkan dialog konfirmasi; `true` berarti lanjut menghapus.
  final Future<bool> Function(Activity) confirmDelete;
  final ValueChanged<Activity> onDelete;

  @override
  Widget build(BuildContext context) {
    final total = activities.fold<double>(
      0,
      (sum, item) => sum + item.emissionKg,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            label: '$heading, total ${formatKg(total)} kilogram',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${formatKg(total)} kg',
                    style: const TextStyle(fontSize: 12, color: trackerMuted),
                  ),
                ],
              ),
            ),
          ),
          TrackerCard(
            padding: EdgeInsets.zero,
            radius: BorderRadius.circular(22),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final (index, activity) in activities.indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: trackerLine,
                      ),
                    _SwipeToDelete(
                      activity: activity,
                      confirmDelete: confirmDelete,
                      onDelete: onDelete,
                      child: ActivityTile(
                        activity: activity,
                        onTap: () => onTap(activity),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Geser ke kiri untuk menampilkan latar merah "Hapus". Pembaca layar
/// mendapat aksi "Hapus" yang sama tanpa perlu menggeser.
class _SwipeToDelete extends StatelessWidget {
  const _SwipeToDelete({
    required this.activity,
    required this.confirmDelete,
    required this.onDelete,
    required this.child,
  });

  final Activity activity;
  final Future<bool> Function(Activity) confirmDelete;
  final ValueChanged<Activity> onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {
      const CustomSemanticsAction(label: 'Hapus'): () async {
        if (await confirmDelete(activity)) onDelete(activity);
      },
    },
    child: Dismissible(
      key: ValueKey('activity-${activity.id}'),
      direction: DismissDirection.endToStart,
      // Baris kembali ke tempatnya jika pengguna memilih Batal.
      confirmDismiss: (_) => confirmDelete(activity),
      onDismissed: (_) => onDelete(activity),
      background: Container(
        color: const Color(0xFFC8372D),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, color: Colors.white),
            SizedBox(height: 2),
            Text(
              'Hapus',
              style: TextStyle(
                fontFamily: 'Figtree',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      child: child,
    ),
  );
}
