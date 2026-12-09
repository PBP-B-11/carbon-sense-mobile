import 'dart:async';

import 'package:carbon_sense_mobile/modules/challenges/screens/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_motion.dart';
import 'package:carbon_sense_mobile/modules/shared/cs_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();
  // The single file these tests came from loaded the real fonts in an
  // earlier layout test and they stayed loaded, so load them here too.
  setUpAll(loadAppFonts);

  group('Motion', () {
    testWidgets('The progress bar slides to its new value', (tester) async {
      final s = ServerState()..gate = Completer<void>();
      await pumpChallenges(tester, serverFor(s));
      int percent() => tester
          .widget<CsProgressBar>(
            find.descendant(
              of: find.byType(ActiveChallengeCard),
              matching: find.byType(CsProgressBar),
            ),
          )
          .percent;
      expect(percent(), 14);

      final button = find.text('Check-in hari ini');
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      // Part of the way between 14% and 29%, not yet there.
      expect(percent(), inExclusiveRange(14, 29));

      await tester.pumpAndSettle();
      expect(percent(), 29);
      s.gate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('Nothing animates on the first frame', (tester) async {
      final s = ServerState();
      await pumpChallenges(tester, serverFor(s));
      // Re-open the page: values must start at their final value.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChallengesPage(client: serverFor(s))),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('1 hari'), findsOneWidget); // streak, not counting up
    });

    testWidgets('Reduced motion skips the animations', (tester) async {
      Widget bar(int percent) => MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(body: AnimatedChallengeBar(percent: percent)),
        ),
      );
      await tester.pumpWidget(bar(10));
      await tester.pumpWidget(bar(80));
      await tester.pump();
      expect(
        tester.widget<CsProgressBar>(find.byType(CsProgressBar)).percent,
        80,
      );
    });

    testWidgets('The celebration plays once per check-in and then stops', (
      tester,
    ) async {
      Widget app(int trigger) => MaterialApp(
        home: Scaffold(
          body: CheckInCelebration(
            trigger: trigger,
            child: const SizedBox(width: 300, height: 120),
          ),
        ),
      );
      await tester.pumpWidget(app(0));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(app(1));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);

      // Same trigger again: nothing new plays.
      await tester.pumpWidget(app(1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Opening a tile flies its icon to the detail page', (
      tester,
    ) async {
      final s = ServerState(joined: false, doneDays: 0);
      await pumpChallenges(tester, serverFor(s));
      await openDetail(tester, 'Pekan Tanpa Kendaraan Pribadi');
      expect(find.byType(Hero), findsOneWidget); // only the detail's icon
      expect(tester.takeException(), isNull);
    });

    testWidgets('The active card opens the detail page without icon clashes', (
      tester,
    ) async {
      // The same challenge has a card and a tile on one screen. Both must not
      // share a Hero tag, or opening the page would throw.
      final s = ServerState();
      await pumpChallenges(tester, serverFor(s));
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      expect(find.text('Detail tantangan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
