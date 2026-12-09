import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Tampilan pertama saat pengguna belum pernah mencatat aktivitas:
/// kartu bergaris putus-putus dengan ajakan mencatat.
class TrackerEmptyState extends StatelessWidget {
  const TrackerEmptyState({super.key, this.actions = const []});

  /// Tombol ajakan mencatat, ditampilkan di bawah teks.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _DashedBorderPainter(
      color: Color(0xFFA9997A),
      radius: BorderRadius.only(
        topLeft: Radius.circular(28),
        topRight: Radius.circular(48),
        bottomRight: Radius.circular(40),
        bottomLeft: Radius.circular(34),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: trackerMint,
            foregroundColor: trackerGreen,
            child: Icon(Icons.spa_outlined),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              'Belum ada aktivitas',
              textAlign: TextAlign.center,
              style: trackerHeading(22),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Catat perjalanan, pemakaian listrik, atau makananmu yang pertama '
            'untuk mulai melihat jejak karbonmu.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: trackerMuted),
          ),
          if (actions.isNotEmpty) ...[const SizedBox(height: 20), ...actions],
        ],
      ),
    ),
  );
}

/// Mengisi latar kartu, lalu menggambar garis tepinya putus-putus.
/// Flutter tidak punya border putus-putus bawaan.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final BorderRadius radius;

  static const _dash = 6.0;
  static const _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = radius.toRRect(Offset.zero & size).deflate(0.75);
    canvas.drawRRect(shape, Paint()..color = trackerPaper);

    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()..addRRect(shape);
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(metric.extractPath(start, start + _dash), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}
