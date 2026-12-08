import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'profile_dashboard.dart';

const authCream = Color(0xFFF1E8D6);
const authGreen = Color(0xFF287547);
const authLime = Color(0xFFCEE769);
const authPaper = Color(0xFFFBF7ED);

const authText = TextStyle(fontFamily: 'Figtree', color: profileInk);

TextStyle authHeading(double size) => profileHeading(size).copyWith(
  fontWeight: FontWeight.w700,
  fontVariations: const [FontVariation('wght', 700)],
);

ButtonStyle authButtonStyle({bool primary = true}) => OutlinedButton.styleFrom(
  backgroundColor: primary ? authGreen : authPaper,
  foregroundColor: primary ? Colors.white : profileInk,
  minimumSize: const Size.fromHeight(52),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  side: const BorderSide(color: profileInk, width: 2),
  textStyle: authText.copyWith(fontWeight: FontWeight.w700, fontSize: 15),
);

class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key, required this.child, this.login = false});

  final Widget child;
  final bool login;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: profileWidth),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -width * (login ? .54 : .41),
                right: -width * (login ? .52 : .48),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: login
                        ? const Color(0xFFE3E8A4)
                        : const Color(0xFFD3E4CA),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: width * (login ? .99 : 1.07),
                  ),
                ),
              ),
              child,
            ],
          );
        },
      ),
    ),
  );
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Carbon Sense',
    excludeSemantics: true,
    child: Row(
      children: [
        const CustomPaint(size: Size(42, 38), painter: _CarbonMark()),
        const SizedBox(width: 14),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: 'Carbon ',
              children: const [
                TextSpan(
                  text: 'Sense',
                  style: TextStyle(
                    color: authGreen,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            style: authHeading(22),
          ),
        ),
      ],
    ),
  );
}

class _CarbonMark extends CustomPainter {
  const _CarbonMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 42, size.height / 38);
    final paint = Paint()
      ..color = profileInk
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    const ring = Rect.fromLTWH(7, 5, 27, 28);
    canvas.drawArc(ring, .87, math.pi * 1.47, false, paint);
    paint
      ..color = authGreen
      ..strokeWidth = 5;
    canvas.drawArc(ring, .87, math.pi * 1.47, false, paint);

    final leaf = Path()
      ..moveTo(23, 20)
      ..quadraticBezierTo(30, 8, 41, 9)
      ..quadraticBezierTo(40, 23, 23, 20)
      ..close();
    paint
      ..color = authLime
      ..style = PaintingStyle.fill;
    canvas.drawPath(leaf, paint);
    paint
      ..color = profileInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(leaf, paint);
    canvas.drawLine(const Offset(24, 20), const Offset(37, 12), paint);
  }

  @override
  bool shouldRepaint(_CarbonMark oldDelegate) => false;
}
