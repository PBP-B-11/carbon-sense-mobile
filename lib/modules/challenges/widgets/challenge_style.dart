import 'package:flutter/material.dart';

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
