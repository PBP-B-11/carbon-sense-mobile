import 'package:carbon_sense_mobile/modules/challenges/widgets/challenge_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenges_fixtures.dart';

/// Long press, screen-reader action and keyboard behaviour of the list page.
void main() {
  installChallengesTestHooks();

  const title = 'Pekan Tanpa Kendaraan Pribadi';

  /// Records what the app asks the platform to do (haptics, clipboard).
  List<MethodCall> recordPlatformCalls(WidgetTester tester) {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return calls;
  }

  Future<void> longPressTile(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(title));
    await tester.pumpAndSettle();
    await tester.longPress(find.text(title));
    await tester.pumpAndSettle();
  }

  group('Long press quick actions', () {
    testWidgets('The sheet offers join, detail and share, with a haptic tick', (
      tester,
    ) async {
      final calls = recordPlatformCalls(tester);
      await pumpChallenges(tester, serverFor(ServerState(joined: false)));

      await longPressTile(tester);

      expect(find.widgetWithText(ListTile, 'Ikuti'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Lihat detail'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Bagikan'), findsOneWidget);
      expect(calls.map((c) => c.method), contains('HapticFeedback.vibrate'));
    });

    testWidgets('"Ikuti" in the sheet joins the challenge', (tester) async {
      final s = ServerState(joined: false, doneDays: 0);
      await pumpChallenges(tester, serverFor(s));

      await longPressTile(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Ikuti'));
      await tester.pumpAndSettle();

      expect(s.posts, ['/api/v1/challenges/$challengeId/join/']);
      expect(find.text('Diikuti'), findsOneWidget);
    });

    testWidgets('"Lihat detail" opens the detail page', (tester) async {
      await pumpChallenges(tester, serverFor(ServerState(joined: false)));

      await longPressTile(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Lihat detail'));
      await tester.pumpAndSettle();

      expect(find.text('Detail tantangan'), findsOneWidget);
    });

    testWidgets('"Bagikan" copies the invitation', (tester) async {
      final calls = recordPlatformCalls(tester);
      await pumpChallenges(tester, serverFor(ServerState(joined: false)));

      await longPressTile(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Bagikan'));
      await tester.pumpAndSettle();

      final copied = calls.singleWhere((c) => c.method == 'Clipboard.setData');
      expect((copied.arguments as Map)['text'], contains(title));
      expect(find.text('Ajakan disalin ke clipboard.'), findsOneWidget);
    });

    testWidgets('Joining is not offered to a guest', (tester) async {
      await pumpGuest(tester, serverFor(ServerState(joined: false)));

      await longPressTile(tester);

      expect(find.widgetWithText(ListTile, 'Ikuti'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Lihat detail'), findsOneWidget);
    });

    testWidgets('Joining is not offered while another challenge is active', (
      tester,
    ) async {
      await pumpChallenges(tester, serverFor(ServerState())); // already active
      await tester.scrollUntilVisible(
        find.text('Hemat Listrik Malam'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Hemat Listrik Malam'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ListTile, 'Ikuti'), findsNothing);
    });
  });

  group('Swipe feedback', () {
    testWidgets('The hint follows the finger and flips past the threshold', (
      tester,
    ) async {
      await pumpChallenges(
        tester,
        serverFor(ServerState(joined: false, doneDays: 0)),
      );
      await tester.scrollUntilVisible(
        find.text(title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final drag = await tester.startGesture(
        tester.getCenter(find.text(title)),
      );
      await drag.moveBy(const Offset(20, 0)); // passes the touch slop
      await drag.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(find.text('Geser untuk ikut'), findsOneWidget);

      await drag.moveBy(const Offset(200, 0)); // well past 40% of the tile
      await tester.pump();
      expect(find.text('Lepas untuk ikut'), findsOneWidget);
      expect(find.text('Geser untuk ikut'), findsNothing);

      await drag.up();
      await tester.pumpAndSettle();
    });
  });

  group('Screen reader action', () {
    Set<String> actionLabels(WidgetTester tester, String challenge) {
      final node = tester.getSemantics(
        find.ancestor(
          of: find.text(challenge),
          matching: find.byType(ChallengeTile),
        ),
      );
      final ids = node.getSemanticsData().customSemanticsActionIds ?? const [];
      return {
        for (final id in ids) CustomSemanticsAction.getAction(id)!.label!,
      };
    }

    testWidgets('A tile that can be joined offers "Ikuti" to a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpChallenges(
        tester,
        serverFor(ServerState(joined: false, doneDays: 0)),
      );
      await tester.scrollUntilVisible(
        find.text(title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(actionLabels(tester, title), {'Ikuti'});
      semantics.dispose();
    });

    testWidgets('A guest tile has no such action', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpGuest(tester, serverFor(ServerState(joined: false)));
      await tester.scrollUntilVisible(
        find.text(title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(actionLabels(tester, title), isEmpty);
      semantics.dispose();
    });
  });

  group('Keyboard', () {
    testWidgets('Scrolling the page closes the keyboard', (tester) async {
      await pumpGuest(tester, serverFor(ServerState(joined: false)));
      await tester.enterText(find.byType(TextField), 'sep');
      await tester.pump();
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(field.widget.focusNode.hasFocus, isFalse);
    });
  });
}
