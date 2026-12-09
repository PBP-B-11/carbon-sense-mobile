import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

// Small animation helpers for the Eco-Challenges screens.
//
// Rules they all follow:
// * Every animation is finite, so nothing keeps the screen busy forever.
// * Values do not animate on the first frame. They start where they belong
//   and only move when they change (a bar fills after a check-in, not every
//   time the page opens). The one exception is the list entrance
//   ([FadeSlideIn]), which is meant to play when an item first appears.
// * They are skipped when the system asks to reduce motion.

/// True when the user turned animations off in the system settings.
bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// How long the helpers animate, or [Duration.zero] when motion is reduced.
Duration _motion(BuildContext context, int milliseconds) =>
    _reduceMotion(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// The shared progress bar, but it slides to a new value instead of jumping.
class AnimatedChallengeBar extends StatelessWidget {
  const AnimatedChallengeBar({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // No `begin`: the first frame already shows [percent].
      tween: Tween<double>(end: percent.toDouble()),
      duration: _motion(context, 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => CsProgressBar(percent: value.round()),
    );
  }
}

/// A number that counts up (or down) to its new value when it changes.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.suffix = '',
    this.style,
    this.overflow,
  });

  final int value;
  final String suffix;
  final TextStyle? style;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(end: value),
      duration: _motion(context, 600),
      curve: Curves.easeOutCubic,
      builder: (context, number, _) =>
          Text('$number$suffix', style: style, overflow: overflow),
    );
  }
}

/// Fades a child in while it slides up a little. [index] delays it, so the
/// items of a list appear one after another.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  /// Milliseconds between two neighbours.
  static const _step = 70;

  /// Milliseconds one item takes to appear.
  static const _base = 320;

  /// Items past this index share the last delay, so a long list does not
  /// keep the user waiting for its bottom rows.
  static const _maxStaggered = 5;

  /// How far (logical pixels) an item starts below its final position.
  static const _slideDistance = 18.0;

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return child;
    final delay = math.min(index, _maxStaggered) * _step;
    final total = _base + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      // The item waits for the first delay/total of the time, then eases in.
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, _slideDistance * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Cross-fades between versions of a block of content. Give every version
/// its own [stateKey]; the same key means "same content, no animation".
class ChallengeStateSwitcher extends StatelessWidget {
  const ChallengeStateSwitcher({
    super.key,
    required this.stateKey,
    required this.child,
  });

  final Object stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _motion(context, 240),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(
        key: ValueKey(stateKey),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Swaps one widget for another with a small "pop". Used for the day dots:
/// the dot of a day that was just checked pops in.
class PopSwitcher extends StatelessWidget {
  const PopSwitcher({super.key, required this.stateKey, required this.child});

  final Object stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _motion(context, 320),
      switchInCurve: Curves.elasticOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}

/// Shows [child] and plays a short burst of confetti over it every time
/// [trigger] goes up (after a confirmed check-in).
class CheckInCelebration extends StatefulWidget {
  const CheckInCelebration({
    super.key,
    required this.trigger,
    required this.child,
  });

  final int trigger;
  final Widget child;

  @override
  State<CheckInCelebration> createState() => _CheckInCelebrationState();
}

class _CheckInCelebrationState extends State<CheckInCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didUpdateWidget(CheckInCelebration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger > oldWidget.trigger && !_reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _ConfettiPainter(_controller)),
          ),
        ),
      ],
    );
  }
}

/// Draws particles flying out of the middle of the card, slowing down and
/// fading as [progress] runs from 0 to 1. Nothing is drawn at 0 or 1.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _count = 18;
  static const _colors = [csAmber, csLichen, csBrand, csInk];

  /// Widest burst, so confetti stays near the card on a tablet.
  static const _maxSpread = 360.0;

  /// How far past the card's half width the outer particles fly.
  static const _overshoot = 24.0;

  /// Odd particles are turned a little (radians) and fly less far, so the
  /// burst looks like two loose rings instead of one neat circle.
  static const _innerTwist = 0.12;
  static const _innerReach = 0.7;

  static const _outerRadius = 5.0;
  static const _innerRadius = 3.5;

  /// Share of its radius a particle loses by the end of the burst.
  static const _shrink = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final eased = Curves.easeOutCubic.transform(t);
    final center = Offset(size.width / 2, size.height / 2);
    final reach = math.min(size.width, _maxSpread) / 2 + _overshoot;
    for (var i = 0; i < _count; i++) {
      // Fixed pattern (no randomness) so it looks the same every time.
      final angle = 2 * math.pi * i / _count + (i.isOdd ? _innerTwist : 0);
      final distance = reach * (i.isEven ? 1.0 : _innerReach) * eased;
      final position = center + Offset.fromDirection(angle, distance);
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: 1 - t);
      canvas.drawCircle(
        position,
        (i.isEven ? _outerRadius : _innerRadius) * (1 - t * _shrink),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
