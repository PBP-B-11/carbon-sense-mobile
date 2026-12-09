import 'package:flutter/material.dart';

import '../../utils/format.dart';
import '../../utils/theme.dart';
import 'form_style.dart';

/// Tombol tanggal yang terlihat seperti kolom isian: "Hari ini", "Kemarin",
/// atau "5 Des 2026". Ketuk untuk membuka kalender.
class ActivityDateField extends StatelessWidget {
  const ActivityDateField({super.key, required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  String get _label {
    final today = DateUtils.dateOnly(DateTime.now());
    if (date == today) return 'Hari ini';
    if (date == today.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${formatShortDate(date)} ${date.year}';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ExcludeSemantics(child: FormLabel('Tanggal')),
      Semantics(
        button: true,
        label: 'Tanggal aktivitas, $_label',
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: trackerInk,
            backgroundColor: trackerPaper,
            side: const BorderSide(color: trackerFieldBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _label,
                  style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const Icon(Icons.expand_more, size: 20),
            ],
          ),
        ),
      ),
    ],
  );
}
