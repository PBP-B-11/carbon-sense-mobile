import 'dart:async';

import 'package:carbon_sense_mobile/modules/challenges/state/challenges_controller.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/challenges_fixtures.dart';

void main() {
  installChallengesTestHooks();
  // The single file these tests came from loaded the real fonts in an
  // earlier layout test and they stayed loaded, so load them here too.
  setUpAll(loadAppFonts);

  group('Optimistic updates', () {
    test('A check-in shows at once and is confirmed by the server', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState()..gate = Completer<void>();
      final controller = controllerFor(s);
      await controller.reload();
      expect(controller.progress!.active!.doneDays, 1);
      expect(controller.progress!.active!.checkedToday, isFalse);

      final running = controller.checkIn(challengeId);
      await pumpEventQueue();

      // The server has not answered, yet the screen already moved on.
      expect(s.posts, hasLength(1));
      expect(controller.busy, isTrue);
      expect(controller.progress!.active!.doneDays, 2);
      expect(controller.progress!.active!.percent, 29);
      expect(controller.progress!.active!.checkedToday, isTrue);
      expect(controller.progress!.streakAtRisk, isFalse);

      s.gate!.complete();
      final outcome = await running;
      expect(outcome.status, ActionStatus.done);
      expect(outcome.reconciled, isTrue);
      expect(controller.busy, isFalse);
      expect(controller.celebrations, 1);
      expect(controller.progress!.active!.doneDays, 2); // the server's number
    });

    test('A refused check-in is rolled back', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState()
        ..gate = Completer<void>()
        ..postStatus = 500;
      final controller = controllerFor(s);
      await controller.reload();

      final running = controller.checkIn(challengeId);
      await pumpEventQueue();
      expect(controller.progress!.active!.doneDays, 2);

      s.gate!.complete();
      final outcome = await running;
      expect(outcome.status, ActionStatus.failed);
      expect(outcome.message, 'Server sedang tidak tersedia. Coba lagi.');
      expect(controller.progress!.active!.doneDays, 1);
      expect(controller.progress!.active!.checkedToday, isFalse);
      expect(controller.celebrations, 0);
      expect(controller.busy, isFalse);
    });

    test(
      'A join updates the tile, the count and the active challenge',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState(joined: false, doneDays: 0)
          ..gate = Completer<void>();
        final controller = controllerFor(s);
        await controller.reload();
        final item = controller.challenges.first;
        expect(item.isJoined, isFalse);
        expect(item.participants, 14);
        expect(controller.progress!.active, isNull);

        final running = controller.join(item);
        await pumpEventQueue();
        expect(controller.challenges.first.isJoined, isTrue);
        expect(controller.challenges.first.participants, 15);
        expect(controller.progress!.active!.challengeId, challengeId);
        expect(controller.progress!.active!.totalDays, 7);

        s.gate!.complete();
        expect((await running).status, ActionStatus.done);
        expect(controller.challenges.first.participants, 15);
      },
    );

    test('A refused join is rolled back', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState(joined: false, doneDays: 0)
        ..gate = Completer<void>()
        ..postStatus = 400;
      final controller = controllerFor(s);
      await controller.reload();

      final running = controller.join(controller.challenges.first);
      await pumpEventQueue();
      s.gate!.complete();

      expect((await running).status, ActionStatus.failed);
      expect(controller.challenges.first.isJoined, isFalse);
      expect(controller.challenges.first.participants, 14);
      expect(controller.progress!.active, isNull);
    });

    test('Leaving clears the active challenge at once', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState()..gate = Completer<void>();
      final controller = controllerFor(s);
      await controller.reload();

      final running = controller.leave(challengeId);
      await pumpEventQueue();
      expect(controller.progress!.active, isNull);
      expect(controller.challenges.first.isJoined, isFalse);
      expect(controller.challenges.first.participants, 14);

      s.gate!.complete();
      expect((await running).status, ActionStatus.done);
    });

    test('A second action is ignored while one is running', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState()..gate = Completer<void>();
      final controller = controllerFor(s);
      await controller.reload();

      final first = controller.checkIn(challengeId);
      await pumpEventQueue();
      final second = await controller.checkIn(challengeId);
      expect(second.status, ActionStatus.ignored);
      expect(s.posts, hasLength(1));

      s.gate!.complete();
      await first;
    });

    test('A guest is told to sign in and nothing is sent', () async {
      final s = ServerState(joined: false, doneDays: 0);
      final controller = controllerFor(s);
      await controller.reload();

      final outcome = await controller.join(controller.challenges.first);
      expect(outcome.status, ActionStatus.signInRequired);
      expect(s.posts, isEmpty);
      expect(controller.challenges.first.isJoined, isFalse);
    });

    test('A rollback never restores the previous account\'s data', () async {
      AuthSession.token.value = 'token-a';
      final s = ServerState()..gate = Completer<void>();
      final controller = controllerFor(s);
      await controller.reload();
      expect(controller.progress!.active, isNotNull); // account A is active

      final running = controller.checkIn(challengeId);
      await pumpEventQueue();

      // Meanwhile another account signs in; it has no active challenge.
      s.joined = false;
      AuthSession.token.value = 'token-b';
      await pumpEventQueue();
      expect(controller.progress!.active, isNull);

      // A's request now fails. Restoring A's saved copy would put A's
      // challenge on B's screen.
      s.postStatus = 500;
      s.gate!.complete();
      final outcome = await running;

      expect(outcome.status, ActionStatus.failed);
      expect(controller.progress!.active, isNull);
      expect(controller.challenges.first.isJoined, isFalse);
    });
  });

  group('Races found in review', () {
    test(
      'A late 401 for the old token does not sign out the new account',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState()..gate = Completer<void>();
        final controller = controllerFor(s);
        await controller.reload();

        final running = controller.checkIn(challengeId);
        await pumpEventQueue();
        s.joined = false;
        AuthSession.token.value = 'token-b';
        await pumpEventQueue();

        // The server answers A's request with "token revoked".
        s.postStatus = 401;
        s.gate!.complete();
        await running;

        expect(AuthSession.token.value, 'token-b');
      },
    );

    test(
      'A failing badges request alone does not make an action unconfirmed',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState(joined: false, doneDays: 0);
        final controller = controllerFor(s);
        await controller.reload();

        s.badgesDown = true;
        final outcome = await controller.join(controller.challenges.first);
        expect(outcome.status, ActionStatus.done);
        expect(outcome.reconciled, isTrue);
        expect(controller.notice, isNotNull, reason: 'the user is still told');
      },
    );

    test(
      'A new account never inherits the list of the previous account',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState();
        final controller = controllerFor(s);
        await controller.reload();
        expect(controller.challenges, isNotEmpty);

        s.listDown = true;
        AuthSession.token.value = 'token-b';
        await pumpEventQueue();
        expect(controller.challenges, isEmpty);
        expect(controller.error, isNotNull);
      },
    );

    test(
      'A quiet refresh started earlier cannot undo an optimistic update',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState();
        final controller = controllerFor(s);
        await controller.reload();

        // A pull-to-refresh is waiting for the server...
        s.listGate = Completer<void>();
        final refresh = controller.reload(silent: true);
        await pumpEventQueue();

        // ...when the user checks in.
        s.gate = Completer<void>();
        final running = controller.checkIn(challengeId);
        await pumpEventQueue();
        expect(controller.progress!.active!.doneDays, 2);

        // The old refresh now finishes with numbers from before the check-in.
        s.listGate!.complete();
        await refresh;
        expect(controller.progress!.active!.doneDays, 2);
        expect(controller.progress!.active!.checkedToday, isTrue);

        s.gate!.complete();
        await running;
        expect(controller.progress!.active!.doneDays, 2);
      },
    );

    testWidgets(
      'The search box keeps its state when the sections above change',
      (tester) async {
        final s = ServerState(joined: false, doneDays: 0);
        await pumpGuest(tester, serverFor(s));

        // A failed refresh puts a notice above the search box...
        s.listDown = true;
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Menampilkan data tersimpan'),
          findsOneWidget,
        );
        final before = tester.state(find.byType(EditableText));

        // ...and the next refresh removes it again: everything below moves up.
        s.listDown = false;
        await tester.tap(find.text('Muat ulang'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Menampilkan data tersimpan'), findsNothing);

        expect(
          identical(tester.state(find.byType(EditableText)), before),
          isTrue,
        );
      },
    );
  });

  group('Cache and search', () {
    test('Choosing the filter that is already active sends nothing', () async {
      final s = ServerState();
      final controller = controllerFor(s);
      await controller.reload();
      final sent = s.listQueries.length;

      controller.setCategory(controller.category);
      controller.setSort(controller.sort);
      await pumpEventQueue();

      expect(s.listQueries, hasLength(sent));
    });

    test('A filter seen before appears instantly and survives an outage', () async {
      final s = ServerState();
      final controller = controllerFor(s);
      await controller.reload();
      controller.setCategory('energi');
      await pumpEventQueue();
      expect(s.listQueries.last['kategori'], 'energi');

      // Back to "all": it was loaded before, so no spinner is needed.
      s.listGate = Completer<void>();
      controller.setCategory('');
      expect(controller.loading, isFalse);
      expect(controller.challenges, isNotEmpty);

      // The refresh fails (offline): the saved list stays, with a notice.
      s.listDown = true;
      s.listGate!.complete();
      await pumpEventQueue();
      expect(controller.error, isNull);
      expect(controller.challenges, isNotEmpty);
      expect(
        controller.notice,
        'Server sedang tidak tersedia. Coba lagi. Menampilkan data tersimpan.',
      );
    });

    test('A filter that was never loaded shows the spinner', () async {
      final s = ServerState();
      final controller = controllerFor(s);
      await controller.reload();
      s.listGate = Completer<void>();
      controller.setCategory('makanan');
      expect(controller.loading, isTrue);
      s.listGate!.complete();
      await pumpEventQueue();
      expect(controller.loading, isFalse);
    });

    test('The same search text is not sent twice unless forced', () async {
      final s = ServerState();
      final controller = controllerFor(s);
      await controller.reload();
      final before = s.listQueries.length;

      controller.search('sepeda');
      await pumpEventQueue();
      controller.search(' sepeda '); // same text once trimmed
      await pumpEventQueue();
      expect(s.listQueries.length, before + 1);
      expect(s.listQueries.last['q'], 'sepeda');

      controller.search('sepeda', force: true);
      await pumpEventQueue();
      expect(s.listQueries.length, before + 2);
    });

    test(
      'Another account never sees the first account\'s cached list',
      () async {
        AuthSession.token.value = 'token-a';
        final s = ServerState();
        final controller = controllerFor(s);
        await controller.reload();
        expect(controller.challenges.first.isJoined, isTrue);

        // B signs in: the cache must not answer for B.
        s.joined = false;
        s.listGate = Completer<void>();
        AuthSession.token.value = 'token-b';
        await pumpEventQueue();
        expect(controller.loading, isTrue);
        s.listGate!.complete();
        await pumpEventQueue();
        expect(controller.challenges.first.isJoined, isFalse);
      },
    );
  });
}
