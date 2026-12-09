import 'package:flutter/material.dart';

const csCanvas = Color(0xFFF1E9D8);
const csSurface = Color(0xFFFFFAF0);
const csSunken = Color(0xFFE6DCC6);
const csInk = Color(0xFF14301F);
const csLeaf = Color(0xFF183D28);
const csForest = Color(0xFF1A3F2A);
const csLichen = Color(0xFFD3E86A);
const csAmber = Color(0xFFF0AE33);

/// Hijau untuk teks (color/text/brand).
const csBrand = Color(0xFF1F6B3F);

/// Hijau untuk latar tombol utama (color/bg/primary).
const csPrimary = Color(0xFF2C7A4B);
const csOnPrimary = Color(0xFFFFFFFF);
const csSky = Color(0xFF1C7590);
const csInfoSoft = Color(0xFFD6EAEF);
const csMoss = Color(0xFFD6E6CC);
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

/// Label miring di atas judul halaman, misalnya "Modul 4, Green Community".
TextStyle csEyebrow() => csHeading(15, color: csBrand).copyWith(
  fontStyle: FontStyle.italic,
  fontWeight: FontWeight.w400,
  fontVariations: const [FontVariation('wght', 400)],
);

/// Judul halaman utama (Display/Large).
TextStyle csDisplay() =>
    csHeading(36).copyWith(height: 40 / 36, letterSpacing: -0.5);

/// Lingkaran hiasan di pojok atas halaman utama tiap tab, sesuai Figma.
/// Harus menjadi anak langsung [Stack] selebar layar.
class CsDecorCircle extends StatelessWidget {
  const CsDecorCircle({super.key, required this.color}) : onLeft = false;

  /// Hanya dipakai Tracker: di pojok kiri dan sedikit lebih kecil.
  const CsDecorCircle.left({super.key, required this.color}) : onLeft = true;

  final Color color;
  final bool onLeft;

  @override
  Widget build(BuildContext context) => Positioned(
    top: onLeft ? -150 : -170,
    left: onLeft ? -150 : null,
    right: onLeft ? null : -160,
    child: IgnorePointer(
      child: SizedBox.square(
        dimension: onLeft ? 360 : 380,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    ),
  );
}

/// Membatasi lebar isi halaman agar tetap rapi di layar lebar.
class CsPageWidth extends StatelessWidget {
  const CsPageWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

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

/// Tombol kembali bulat dari design system.
class CsBackButton extends StatelessWidget {
  const CsBackButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Kembali',
      child: InkWell(
        // maybePop menghormati PopScope, misalnya saat sedang menyimpan.
        onTap: onTap ?? () => Navigator.of(context).maybePop(),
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
      ),
    );
  }
}

/// Circle with a dashed outline, used for locked badges and "today" markers.
class CsDashedCircle extends StatelessWidget {
  const CsDashedCircle({
    super.key,
    required this.size,
    this.fill = csSunken,
    this.dashColor = csBorderDefault,
    this.child,
  });

  final double size;
  final Color fill;
  final Color dashColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DashedCirclePainter(fill: fill, dashColor: dashColor),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: child),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.fill, required this.dashColor});

  final Color fill;
  final Color dashColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = fill);

    final stroke = Paint()
      ..color = dashColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius - 1));
    const dash = 4.0;
    const gap = 3.5;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), stroke);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) =>
      old.fill != fill || old.dashColor != dashColor;
}

/// Green primary button with the hard ink drop shadow from the Figma kit.
class CsPrimaryButton extends StatelessWidget {
  const CsPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 52,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled ? Colors.white : csBorderDefault;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: enabled ? csPrimary : csSunken,
          borderRadius: BorderRadius.circular(999),
          boxShadow: enabled
              ? const [BoxShadow(color: csInk, offset: Offset(0, 4))]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPressed,
            child: SizedBox(
              height: height,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: foreground),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded card with the Carbon Sense border. Pass [onTap] to make the whole
/// card tappable (with a ripple); pass a darker [borderColor] and a larger
/// [borderWidth] to highlight it.
class CsCard extends StatelessWidget {
  const CsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = csSurface,
    this.borderColor = csBorderSubtle,
    this.borderWidth = 1,
    this.radius = csCardRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: onTap == null
          ? content
          : InkWell(borderRadius: radius, onTap: onTap, child: content),
    );
  }
}

/// Filled circle with an icon inside, e.g. the round icon next to a title.
class CsIconCircle extends StatelessWidget {
  const CsIconCircle({
    super.key,
    required this.icon,
    this.size = 44,
    this.color = csWarningSoft,
  });

  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: csInk, size: size / 2),
    );
  }
}

/// Small rounded label such as "+120 poin". Give it a [borderColor] for the
/// outlined look, or leave it out for a flat pill.
class CsPill extends StatelessWidget {
  const CsPill(
    this.label, {
    super.key,
    this.color = csAmber,
    this.borderColor = csInk,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  });

  final String label;
  final Color color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1.5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: csInk,
        ),
      ),
    );
  }
}
