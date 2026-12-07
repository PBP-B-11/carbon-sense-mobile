import 'package:flutter/material.dart';

const csCanvas = Color(0xFFF1E9D8);
const csSurface = Color(0xFFFFFAF0);
const csSunken = Color(0xFFE6DCC6);
const csInk = Color(0xFF14301F);
const csLeaf = Color(0xFF183D28);
const csLichen = Color(0xFFD3E86A);
const csAmber = Color(0xFFF0AE33);
const csBrand = Color(0xFF1F6B3F);
const csOnDark = Color(0xFFF6F0E0);
const csMuted = Color(0xFF55604F);
const csBorderSubtle = Color(0xFFDCCFB4);
const csBorderDefault = Color(0xFF8A7D60);
const csWarningSoft = Color(0xFFF9EBC8);
const csSuccessSoft = Color(0xFFE5F2DC);
const csDanger = Color(0xFFA9231D);

const csCardRadius = BorderRadius.only(
  topLeft: Radius.circular(20),
  topRight: Radius.circular(36),
  bottomRight: Radius.circular(24),
  bottomLeft: Radius.circular(28),
);

const csHeroRadius = BorderRadius.only(
  topLeft: Radius.circular(28),
  topRight: Radius.circular(64),
  bottomRight: Radius.circular(44),
  bottomLeft: Radius.circular(56),
);

TextStyle csHeading(double size, {Color color = csInk}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  fontWeight: FontWeight.w700,
  fontVariations: const [FontVariation('wght', 700)],
  height: 1.15,
  color: color,
);

class CsProgressBar extends StatelessWidget {
  const CsProgressBar({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final factor = (percent.clamp(0, 100)) / 100.0;
    return Container(
      height: 10,
      width: double.infinity,
      decoration: BoxDecoration(
        color: csSunken,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: factor,
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: csAmber,
              borderRadius: BorderRadius.circular(999),
              border: factor > 0 ? Border.all(color: csInk, width: 1.5) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class CsBackButton extends StatelessWidget {
  const CsBackButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => Navigator.of(context).pop(),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: csSurface,
          shape: BoxShape.circle,
          border: Border.all(color: csInk, width: 2),
        ),
        child: const Icon(Icons.chevron_left, color: csInk, size: 24),
      ),
    );
  }
}
