import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Maps the icon name sent by the server (e.g. "bike") to a Flutter icon.
/// Unknown names fall back to a trophy, so a new server icon never crashes.
IconData challengeIconData(String name) => switch (name) {
  'bike' => Icons.pedal_bike_outlined,
  'train-front' || 'train' => Icons.train_outlined,
  'bus' => Icons.directions_bus_outlined,
  'footprints' || 'walk' => Icons.directions_walk_outlined,
  'zap' || 'bolt' => Icons.bolt_outlined,
  'lightbulb' => Icons.lightbulb_outline,
  'plug' => Icons.power_outlined,
  'utensils' || 'salad' => Icons.restaurant_outlined,
  'leaf' || 'sprout' => Icons.eco_outlined,
  'flame' => Icons.local_fire_department_outlined,
  'trophy' => Icons.emoji_events_outlined,
  'award' || 'medal' => Icons.workspace_premium_outlined,
  'tumbler' => Icons.local_drink_outlined,
  'recycle' => Icons.recycling_outlined,
  'sun' => Icons.wb_sunny_outlined,
  'car' => Icons.directions_car_outlined,
  'star' => Icons.star_outline,
  _ => Icons.emoji_events_outlined,
};

/// Fully rounded ends, used by pills and buttons.
const challengePillRadius = BorderRadius.all(Radius.circular(999));

/// Small bold green text, e.g. "1 aktif" or "Lihat semua".
const challengeAccentLabel = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: csBrand,
);

/// Height of the "Masuk" button shown to guests.
const challengeSignInButtonHeight = 46.0;

/// A filled circle with an ink border and an ink icon in the middle, e.g. the
/// badges button in the header or an earned badge.
class ChallengeRingIcon extends StatelessWidget {
  const ChallengeRingIcon({
    super.key,
    required this.icon,
    required this.size,
    this.color = csSurface,
    this.borderWidth = 2,
    this.iconSize,
  });

  final IconData icon;

  /// Diameter of the circle, border included.
  final double size;

  /// Fill colour.
  final Color color;
  final double borderWidth;

  /// Defaults to the ambient [IconTheme] size.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: csInk, width: borderWidth),
      ),
      child: Icon(icon, size: iconSize, color: csInk),
    );
  }
}

/// Hero tag shared by a challenge tile and its detail page, so the icon flies
/// from one to the other.
String challengeHeroTag(String challengeId) => 'challenge-icon-$challengeId';

/// Opens a screen with a short fade and a small slide up instead of the
/// platform default.
class ChallengePageRoute<T> extends PageRouteBuilder<T> {
  ChallengePageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeIn,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}
