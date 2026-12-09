import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();

  test('Challenge icons from the server map to dedicated icons', () {
    // Every icon name used by the seeded Django catalogue and badges.
    const seeded = [
      'award',
      'bike',
      'leaf',
      'sprout',
      'sun',
      'train-front',
      'utensils',
      'zap',
    ];
    final fallback = challengeIconData('unknown-icon');
    for (final name in seeded) {
      expect(
        challengeIconData(name),
        isNot(fallback),
        reason: 'icon "$name" falls back to the generic trophy',
      );
    }
    expect(challengeIconData('sun'), Icons.wb_sunny_outlined);
  });
}
