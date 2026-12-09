import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Petunjuk "Ketuk untuk mengubah · geser ke kiri untuk menghapus".
///
/// Pembaca layar tidak membacanya karena tiap baris sudah punya aksi
/// "Hapus" sendiri.
class GestureHint extends StatelessWidget {
  const GestureHint({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
      child: Row(
        children: [
          Icon(Icons.swipe_left_outlined, size: 16, color: trackerMuted),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Ketuk untuk mengubah · geser ke kiri untuk menghapus',
              style: TextStyle(fontSize: 12, color: trackerMuted),
            ),
          ),
        ],
      ),
    ),
  );
}
