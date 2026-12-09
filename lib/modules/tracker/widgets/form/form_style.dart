import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Label tebal di atas kolom form, misalnya "Kategori" atau "Tanggal".
class FormLabel extends StatelessWidget {
  const FormLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );
}

/// Tampilan kolom isian Tracker: latar kertas, sudut 12, garis merah saat galat.
///
/// Semua teks di dalamnya diberi Figtree karena tidak ikut [DefaultTextStyle].
InputDecoration trackerInputDecoration({String? hint, String? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontFamily: 'Figtree', color: trackerMuted),
    suffixText: suffix,
    suffixStyle: const TextStyle(
      fontFamily: 'Figtree',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: trackerInk,
    ),
    isDense: true,
    filled: true,
    fillColor: trackerPaper,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: border(trackerFieldBorder),
    focusedBorder: border(trackerInk, 2),
    errorBorder: border(trackerDanger),
    focusedErrorBorder: border(trackerDanger, 2),
    errorStyle: const TextStyle(
      fontFamily: 'Figtree',
      color: trackerDanger,
      fontSize: 12,
    ),
    errorMaxLines: 2,
  );
}
