import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

const newsSoft = csInfoSoft;
const newsStrong = csSky;

/// Teks isi dengan Figtree. `fontVariations` diperlukan karena fontnya variabel.
TextStyle communityText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = csInk,
}) => TextStyle(
  fontFamily: 'Figtree',
  fontSize: size,
  fontWeight: weight,
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  height: 1.45,
  color: color,
);

/// Menyamakan font bawaan widget Material (tombol, dsb.) dengan design system:
/// Figtree, dan tebal untuk label tombol.
class CommunityTheme extends StatelessWidget {
  const CommunityTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.apply(fontFamily: 'Figtree');
    return Theme(
      data: theme.copyWith(
        textTheme: text.copyWith(
          labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      child: child,
    );
  }
}

/// Isi snackbar. Warnanya terang karena latar snackbar gelap.
Widget communitySnackText(String message) =>
    Text(message, style: communityText(14, color: csSurface));
