import 'package:carbon_sense_mobile/modules/challenges/models/challenge_models.dart';
import 'package:carbon_sense_mobile/modules/challenges/screens/challenge_badges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/active_challenge_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_progress_card.dart';
import 'package:carbon_sense_mobile/modules/challenges/widgets/challenges_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();
  // Every layout test runs with the app fonts (some load them themselves).
  setUpAll(loadAppFonts);

  testWidgets('Seven day dots fit on a 320dp wide screen', (tester) async {
    await loadAppFonts();
    useScreen(tester, width: 320);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: ChallengeProgressCard(
              active: ActiveChallengeProgress(
                challengeId: challengeId,
                title: 'x',
                doneDays: 3,
                totalDays: 7,
                percent: 42,
                checkedToday: false,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    for (var day = 1; day <= 7; day++) {
      expect(find.text('H$day'), findsOneWidget);
    }
  });

  for (final scale in [1.5, 2.0]) {
    testWidgets('Badges summary wraps at text scale $scale', (tester) async {
      await loadAppFonts();
      useScreen(tester, scale: scale);
      await tester.pumpWidget(
        MaterialApp(
          home: ChallengeBadgesPage(
            badges: [for (final b in sampleBadges) ChallengeBadge.fromJson(b)],
            points: 12500,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('12500 poin'), findsOneWidget);
    });

    testWidgets('Signed-in page has no overflow at text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, width: 320, scale: scale);
      await pumpChallenges(
        tester,
        activeClient(doneDays: 3, startedAt: '2026-11-29'),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ActiveChallengeCard), findsOneWidget);
    });
  }

  for (final scale in [1.5, 2.0]) {
    testWidgets('Detail page has no overflow at 320dp, text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, width: 320, scale: scale);
      await pumpChallenges(
        tester,
        activeClient(doneDays: 3, startedAt: '2026-11-29'),
      );
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();

      // The progress card sits below the tall hero, so scroll down to it.
      await tester.scrollUntilVisible(
        find.byType(ChallengeProgressCard),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ChallengeProgressCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.3, 1.5, 2.0]) {
    testWidgets('Badge requirement text is not cut off at text scale $scale', (
      tester,
    ) async {
      await loadAppFonts();
      useScreen(tester, scale: scale);
      const requirement =
          'Check-in 7 hari berturut-turut tanpa terlewat satu hari pun';
      await tester.pumpWidget(
        MaterialApp(
          home: ChallengeBadgesPage(
            badges: [
              for (var i = 0; i < 6; i++)
                ChallengeBadge.fromJson({
                  'name': 'Hijau 7 hari',
                  'requirement': requirement,
                  'icon': 'flame',
                  'earned_at': i < 2 ? '2026-11-29' : null,
                }),
            ],
            points: 0,
          ),
        ),
      );

      // The grid cell gives the text a fixed height; the text must fit it.
      final text = tester.renderObject<RenderParagraph>(
        find.text(requirement).first,
      );
      final needed = text.getMaxIntrinsicHeight(text.size.width);
      expect(text.size.height, greaterThanOrEqualTo(needed - 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  group('Wide screens', () {
    // Like the Profil module, Challenges stays as wide as the navigation pill
    // (480 dp) however big the window is.
    Future<void> pumpAt(
      WidgetTester tester,
      double width,
      double height, {
      double scale = 1,
    }) async {
      await loadAppFonts();
      useTablet(tester, width: width, h: height);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpChallenges(tester, serverFor(ServerState()));
    }

    for (final size in const [
      (1280.0, 800.0),
      (1024.0, 768.0),
      (768.0, 1024.0),
    ]) {
      testWidgets('The list stays 480 wide at ${size.$1.toInt()}', (
        tester,
      ) async {
        await pumpAt(tester, size.$1, size.$2);
        final header = tester.getRect(find.byType(ChallengesHeader));
        // 480 minus 20 dp padding on each side, centred on the screen.
        expect(header.width, 440);
        expect(header.center.dx, closeTo(size.$1 / 2, 1));
        final mine = tester.getTopLeft(find.text('Tantangan saya'));
        final all = tester.getTopLeft(find.text('Tantangan tersedia'));
        expect(all.dx, mine.dx, reason: 'one column, never side by side');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('The detail page stays 480 wide', (tester) async {
      await pumpAt(tester, 1280, 800);
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ChallengeProgressCard)).width, 440);
      expect(tester.takeException(), isNull);
    });

    testWidgets('The badges page stays 480 wide', (tester) async {
      useTablet(tester, width: 1280, h: 800);
      await tester.pumpWidget(
        const MaterialApp(
          home: ChallengeBadgesPage(
            badges: [
              ChallengeBadge(
                name: 'Lencana',
                requirement: 'Syarat',
                icon: 'award',
                earnedAt: null,
              ),
            ],
            points: 10,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ListView)).width, 480);
      expect(tester.takeException(), isNull);
    });

    for (final scale in const [1.3, 2.0]) {
      testWidgets('No overflow on a big window at text scale $scale', (
        tester,
      ) async {
        await pumpAt(tester, 1280, 800, scale: scale);
        await tester.scrollUntilVisible(
          find.text('Hemat Listrik Malam'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
