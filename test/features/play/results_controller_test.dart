import 'dart:async';

import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/application/results_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'results_test_helpers.dart';

/// The names of the rows of [state], in order.
List<String> _names(ResultsLeaderboardState state) => [
  for (final entry in state.entries) entry.name,
];

const _otherRows = [
  LeaderboardEntry(
    rank: 1,
    name: 'Ara Matias',
    duration: Duration(minutes: 3, seconds: 30),
    percent: 100,
    correct: 20,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 2,
    name: 'Owl_4821',
    visibility: RankingVisibility.nickname,
    duration: Duration(minutes: 6, seconds: 59),
    percent: 80,
    correct: 16,
    total: 20,
    isYou: true,
  ),
];

void main() {
  group('the leaderboard state', () {
    test('you is the row of the current user, if there is one', () {
      const state = ResultsLeaderboardState(
        scope: LeaderboardScope.friend,
        status: ResultsLeaderboardStatus.ready,
        entries: sampleLeaderboard,
      );
      expect(state.you?.name, 'Owl_4821');
      expect(state.you?.rank, 4);
      expect(
        state.copyWith(entries: const []).you,
        isNull,
        reason: 'no rows, no you',
      );
      expect(
        state.copyWith(entries: [sampleLeaderboard.first]).you,
        isNull,
        reason: 'rows without the user',
      );
    });

    test('copyWith keeps what it is not given', () {
      const state = ResultsLeaderboardState(
        scope: LeaderboardScope.link,
        status: ResultsLeaderboardStatus.failed,
      );
      expect(state.copyWith().scope, LeaderboardScope.link);
      expect(state.copyWith().status, ResultsLeaderboardStatus.failed);
      expect(
        state.copyWith(status: ResultsLeaderboardStatus.ready).scope,
        LeaderboardScope.link,
      );
      expect(
        const ResultsLeaderboardState(scope: LeaderboardScope.link).status,
        ResultsLeaderboardStatus.loading,
        reason: 'a new state is loading',
      );
    });
  });

  group('ResultsLeaderboardController: the first load', () {
    test('starts loading on Friend, as the design draws it', () async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      expect(
        ResultsLeaderboardController.initialScope,
        LeaderboardScope.friend,
      );
      expect(h.state.scope, LeaderboardScope.friend);
      expect(h.state.status, ResultsLeaderboardStatus.loading);
      expect(h.state.entries, isEmpty);
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
      expect(leaderboard.quizzes, [sampleQuizId]);

      gate.complete();
      await pumpEventQueue();
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(_names(h.state), [
        'Joshua Rosales',
        'Big Mac',
        'Anonymous Hoot',
        'Owl_4821',
      ]);
      expect(h.state.scope, LeaderboardScope.friend);
      expect(leaderboard.scopes, hasLength(1), reason: 'asked once');
    });

    test('loads nothing until the screen reads it', () async {
      final leaderboard = StubLeaderboard();
      final container = newContainer(leaderboard: leaderboard);
      await pumpEventQueue();
      expect(leaderboard.scopes, isEmpty);
      container.read(resultsLeaderboardProvider(sampleQuizId));
      await pumpEventQueue();
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
    });

    test(
      'a failed load is a failed section, not an error that escapes',
      () async {
        final leaderboard = StubLeaderboard()..before = failCalls({1});
        final h = await LeaderboardHarness.open(leaderboard: leaderboard);
        expect(h.state.status, ResultsLeaderboardStatus.failed);
        expect(
          h.state.scope,
          LeaderboardScope.friend,
          reason: 'the chip stays',
        );
        expect(h.state.entries, isEmpty);
      },
    );

    test(
      'retry loads the chosen chip again, with a loader meanwhile',
      () async {
        final gate = Completer<void>();
        final leaderboard = StubLeaderboard()
          ..before = (call, scope) async {
            if (call == 1) throw stubFailure;
            if (call == 2) await gate.future;
          };
        final h = await LeaderboardHarness.open(leaderboard: leaderboard);
        expect(h.state.status, ResultsLeaderboardStatus.failed);

        unawaited(h.controller.retry());
        await pumpEventQueue();
        expect(h.state.status, ResultsLeaderboardStatus.loading);

        gate.complete();
        await pumpEventQueue();
        expect(h.state.status, ResultsLeaderboardStatus.ready);
        expect(h.state.entries, hasLength(4));
        expect(leaderboard.scopes, [
          LeaderboardScope.friend,
          LeaderboardScope.friend,
        ]);
      },
    );

    test('the empty scenario is ready with no rows', () async {
      final h = await LeaderboardHarness.open(config: emptyConfig);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(h.state.entries, isEmpty);
    });

    test('the error scenario fails', () async {
      final h = await LeaderboardHarness.open(config: errorConfig);
      expect(h.state.status, ResultsLeaderboardStatus.failed);
    });
  });

  group('ResultsLeaderboardController: the chips', () {
    test('a chip is chosen at once and loads its own rows', () async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()
        ..rowsByScope[LeaderboardScope.classScope] = _otherRows
        ..before = holdCalls({2: gate});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      expect(h.state.entries, hasLength(4));

      unawaited(h.controller.selectScope(LeaderboardScope.classScope));
      await pumpEventQueue();
      expect(h.state.scope, LeaderboardScope.classScope);
      expect(h.state.status, ResultsLeaderboardStatus.loading);
      expect(h.state.entries, isEmpty, reason: 'the old rows are gone');

      gate.complete();
      await pumpEventQueue();
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(_names(h.state), ['Ara Matias', 'Owl_4821']);
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.classScope,
      ]);
    });

    test('every chip asks for its own scope, for the same quiz', () async {
      final leaderboard = StubLeaderboard();
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      for (final scope in [
        LeaderboardScope.classScope,
        LeaderboardScope.link,
        LeaderboardScope.friend,
      ]) {
        await h.controller.selectScope(scope);
        expect(h.state.scope, scope);
        expect(h.state.status, ResultsLeaderboardStatus.ready);
      }
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.classScope,
        LeaderboardScope.link,
        LeaderboardScope.friend,
      ]);
      expect(leaderboard.quizzes, everyElement(sampleQuizId));
    });

    test('a tap on the chosen chip does not ask again', () async {
      final leaderboard = StubLeaderboard();
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      await h.controller.selectScope(LeaderboardScope.friend);
      await h.controller.selectScope(LeaderboardScope.link);
      await h.controller.selectScope(LeaderboardScope.link);
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.link,
      ]);
    });

    test(
      'a tap on the chosen chip while it loads does not ask again',
      () async {
        final gate = Completer<void>();
        final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
        final h = await LeaderboardHarness.open(leaderboard: leaderboard);
        await h.controller.selectScope(LeaderboardScope.friend);
        expect(leaderboard.scopes, hasLength(1));
        gate.complete();
        await pumpEventQueue();
        expect(h.state.status, ResultsLeaderboardStatus.ready);
      },
    );

    test('a tap on the chosen chip asks again when its rows failed', () async {
      final leaderboard = StubLeaderboard()..before = failCalls({1});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      expect(h.state.status, ResultsLeaderboardStatus.failed);

      await h.controller.selectScope(LeaderboardScope.friend);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(leaderboard.scopes, hasLength(2));
    });

    test('another chip can be chosen while the rows show an error', () async {
      final leaderboard = StubLeaderboard()..before = failCalls({2});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      await h.controller.selectScope(LeaderboardScope.classScope);
      expect(h.state.status, ResultsLeaderboardStatus.failed);
      expect(h.state.scope, LeaderboardScope.classScope);
      expect(h.state.entries, isEmpty);

      await h.controller.selectScope(LeaderboardScope.link);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(h.state.scope, LeaderboardScope.link);
      expect(h.state.entries, hasLength(4));
    });

    test('an older, slower answer does not replace the newest chip', () async {
      final slow = Completer<void>();
      final leaderboard = StubLeaderboard()
        ..rowsByScope[LeaderboardScope.classScope] = _otherRows
        ..before = holdCalls({2: slow});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);

      unawaited(h.controller.selectScope(LeaderboardScope.classScope)); // held
      await pumpEventQueue();
      await h.controller.selectScope(LeaderboardScope.link); // answers at once
      expect(h.state.scope, LeaderboardScope.link);
      expect(h.state.entries, hasLength(4));

      // The Class rows come in last.
      slow.complete();
      await pumpEventQueue();
      expect(h.state.scope, LeaderboardScope.link);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(_names(h.state), hasLength(4), reason: 'still the Link rows');
      expect(_names(h.state), isNot(contains('Ara Matias')));
    });

    test(
      'an older, slower failure does not show over the newest rows',
      () async {
        final slow = Completer<void>();
        final leaderboard = StubLeaderboard()..before = holdCalls({2: slow});
        final h = await LeaderboardHarness.open(leaderboard: leaderboard);

        unawaited(
          h.controller.selectScope(LeaderboardScope.classScope),
        ); // held
        await pumpEventQueue();
        await h.controller.selectScope(LeaderboardScope.link);
        slow.completeError(stubFailure);
        await pumpEventQueue();
        expect(h.state.status, ResultsLeaderboardStatus.ready);
        expect(h.state.scope, LeaderboardScope.link);
      },
    );

    test('rows that were asked for twice are the newest\'s', () async {
      final first = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({2: first});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      unawaited(h.controller.selectScope(LeaderboardScope.link)); // held
      await pumpEventQueue();
      // Back to Friend, which answers at once; Link's answer is then old.
      await h.controller.selectScope(LeaderboardScope.friend);
      first.complete();
      await pumpEventQueue();
      expect(h.state.scope, LeaderboardScope.friend);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
    });
  });

  group('ResultsLeaderboardController: refresh', () {
    test(
      'asks again for the chosen chip and keeps the rows meanwhile',
      () async {
        final gate = Completer<void>();
        final leaderboard = StubLeaderboard()
          ..rowsByScope[LeaderboardScope.classScope] = _otherRows
          ..before = holdCalls({3: gate});
        final h = await LeaderboardHarness.open(leaderboard: leaderboard);
        await h.controller.selectScope(LeaderboardScope.classScope);
        expect(_names(h.state), ['Ara Matias', 'Owl_4821']);

        // The user's row changes under the new choice.
        leaderboard.rowsByScope[LeaderboardScope.classScope] = [
          _otherRows.first,
          _otherRows.last.copyWith(
            name: 'Bryan',
            visibility: RankingVisibility.displayName,
          ),
        ];
        unawaited(h.controller.refresh());
        await pumpEventQueue();
        expect(
          h.state.status,
          ResultsLeaderboardStatus.ready,
          reason: 'no loader',
        );
        expect(_names(h.state), [
          'Ara Matias',
          'Owl_4821',
        ], reason: 'the old rows');

        gate.complete();
        await pumpEventQueue();
        expect(_names(h.state), ['Ara Matias', 'Bryan']);
        expect(h.state.scope, LeaderboardScope.classScope, reason: 'same chip');
        expect(leaderboard.scopes.last, LeaderboardScope.classScope);
        expect(leaderboard.scopes, hasLength(3));
      },
    );

    test('a failed refresh shows the failure under the same chip', () async {
      final leaderboard = StubLeaderboard()..before = failCalls({2});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      await h.controller.refresh();
      expect(h.state.status, ResultsLeaderboardStatus.failed);
      expect(h.state.scope, LeaderboardScope.friend);

      await h.controller.retry();
      expect(h.state.status, ResultsLeaderboardStatus.ready);
      expect(h.state.entries, hasLength(4));
    });

    test('a chip chosen meanwhile beats the refresh', () async {
      final slow = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({2: slow});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      unawaited(h.controller.refresh()); // held
      await pumpEventQueue();
      await h.controller.selectScope(LeaderboardScope.link);
      slow.complete();
      await pumpEventQueue();
      expect(h.state.scope, LeaderboardScope.link);
      expect(h.state.status, ResultsLeaderboardStatus.ready);
    });
  });

  group('ResultsLeaderboardController: leaving', () {
    test('leaving while the first load runs does not throw', () async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse);
      gate.complete();
      await pumpEventQueue();
    });

    test('leaving while a load fails late does not throw', () async {
      final gate = Completer<void>();
      final leaderboard = StubLeaderboard()..before = holdCalls({1: gate});
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      h.leave();
      await pumpEventQueue();
      gate.completeError(stubFailure);
      await pumpEventQueue();
    });

    test('leaving, then opening again loads from the start', () async {
      final leaderboard = StubLeaderboard();
      final h = await LeaderboardHarness.open(leaderboard: leaderboard);
      await h.controller.selectScope(LeaderboardScope.link);
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse);

      final again = h.container.listen(
        resultsLeaderboardProvider(sampleQuizId),
        (_, _) {},
      );
      await pumpEventQueue();
      expect(again.read().scope, LeaderboardScope.friend, reason: 'a new page');
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.link,
        LeaderboardScope.friend,
      ]);
    });

    test('each quiz has a leaderboard of its own', () async {
      final leaderboard = StubLeaderboard();
      final container = newContainer(leaderboard: leaderboard);
      container
        ..listen(resultsLeaderboardProvider('quiz-a'), (_, _) {})
        ..listen(resultsLeaderboardProvider('quiz-b'), (_, _) {});
      await pumpEventQueue();
      expect(leaderboard.quizzes, ['quiz-a', 'quiz-b']);
    });
  });

  group('RankingPrivacyController: loading', () {
    test('loads the names and the saved choice', () async {
      final profile = StubProfile(visibility: RankingVisibility.anonymous);
      final h = await PrivacyHarness.open(profile: profile);
      expect(h.state.hasValue, isTrue);
      expect(h.data.username, 'Bryan', reason: 'the username is the name');
      expect(h.data.nickname, 'Owl_4821');
      expect(h.data.saved, RankingVisibility.anonymous);
      expect(h.data.selected, RankingVisibility.anonymous);
      expect(h.data.changed, isFalse);
      expect(h.data.saving, isFalse);
      expect(h.data.saveFailed, isFalse);
      expect(profile.profileFetches, 1);
      expect(profile.visibilityFetches, 1);
    });

    test('stays loading until the choice has answered', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeFetchVisibility = () => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      expect(h.state.isLoading, isTrue);
      expect(h.state.hasValue, isFalse);
      gate.complete();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
    });

    test('stays loading until the profile has answered', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeFetchProfile = () => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      expect(h.state.isLoading, isTrue);
      gate.complete();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
      expect(h.data.username, 'Bryan');
    });

    test('a failed profile is an error, and reload asks again', () async {
      var fail = true;
      final profile = StubProfile()
        ..beforeFetchProfile = () async {
          if (fail) throw stubFailure;
        };
      final h = await PrivacyHarness.open(profile: profile);
      expect(h.state.hasError, isTrue);
      expect(h.state.hasValue, isFalse);

      fail = false;
      h.controller.reload();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
      expect(h.data.username, 'Bryan');
      expect(profile.profileFetches, 2, reason: 'the profile is fetched again');
      expect(profile.visibilityFetches, 2);
    });

    test('a failed choice is an error, and reload asks again', () async {
      var fail = true;
      final profile = StubProfile()
        ..beforeFetchVisibility = () async {
          if (fail) throw stubFailure;
        };
      final h = await PrivacyHarness.open(profile: profile);
      expect(h.state.hasError, isTrue);

      fail = false;
      h.controller.reload();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
    });

    test('the error scenario fails, the empty one loads', () async {
      final failing = await PrivacyHarness.open(config: errorConfig);
      expect(failing.state.hasError, isTrue);
      final empty = await PrivacyHarness.open(config: emptyConfig);
      expect(empty.state.hasValue, isTrue);
      expect(
        empty.data.saved,
        sampleRankingVisibility,
        reason: "the sample's saved choice",
      );
    });
  });

  group('RankingPrivacyController: choosing', () {
    test('select moves the radio and leaves what is saved', () async {
      final h = await PrivacyHarness.open(profile: StubProfile());
      h.controller.select(RankingVisibility.anonymous);
      expect(h.data.selected, RankingVisibility.anonymous);
      expect(h.data.saved, RankingVisibility.nickname);
      expect(h.data.changed, isTrue);

      h.controller.select(RankingVisibility.nickname);
      expect(h.data.changed, isFalse, reason: 'back to what is saved');
    });

    test('select does nothing before the data is in', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeFetchVisibility = () => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.anonymous);
      expect(h.state.isLoading, isTrue);
      gate.complete();
      await pumpEventQueue();
      expect(h.data.selected, RankingVisibility.nickname);
    });

    test('a pick clears the failure of the last save', () async {
      final profile = StubProfile()..beforeSave = failSaves({1});
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.displayName);
      expect(await h.controller.save(), isFalse);
      expect(h.data.saveFailed, isTrue);

      h.controller.select(RankingVisibility.anonymous);
      expect(h.data.saveFailed, isFalse);
    });
  });

  group('RankingPrivacyController: saving', () {
    test('stores the choice once, and says so', () async {
      final profile = StubProfile();
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.displayName);
      expect(await h.controller.save(), isTrue);

      expect(profile.saved, [RankingVisibility.displayName]);
      expect(profile.visibility, RankingVisibility.displayName);
      expect(h.data.saved, RankingVisibility.displayName);
      expect(h.data.selected, RankingVisibility.displayName);
      expect(h.data.changed, isFalse);
      expect(h.data.saving, isFalse);
      expect(h.data.saveFailed, isFalse);
    });

    test('is busy while the repository works, and then done', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeSave = (_) => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.anonymous);

      final saving = h.controller.save();
      expect(h.data.saving, isTrue, reason: 'busy before the first await');
      await pumpEventQueue();
      expect(h.data.saving, isTrue);
      expect(profile.saved, isEmpty);

      gate.complete();
      expect(await saving, isTrue);
      expect(h.data.saving, isFalse);
    });

    test(
      'one save at a time: a second call while one runs is turned away',
      () async {
        final gate = Completer<void>();
        final profile = StubProfile()..beforeSave = (_) => gate.future;
        final h = await PrivacyHarness.open(profile: profile);
        h.controller.select(RankingVisibility.anonymous);

        final first = h.controller.save();
        expect(await h.controller.save(), isFalse, reason: 'a double tap');
        expect(profile.attempts, [RankingVisibility.anonymous]);

        gate.complete();
        expect(await first, isTrue);
        expect(profile.saved, [
          RankingVisibility.anonymous,
        ], reason: 'stored once');
      },
    );

    test('a pick while a save runs is ignored', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeSave = (_) => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.anonymous);
      final saving = h.controller.save();

      h.controller.select(RankingVisibility.displayName);
      expect(h.data.selected, RankingVisibility.anonymous);
      gate.complete();
      await saving;
      expect(profile.saved, [RankingVisibility.anonymous]);
      expect(h.data.selected, RankingVisibility.anonymous);
    });

    test('a failed save keeps the pick and says it failed', () async {
      final profile = StubProfile()..beforeSave = failSaves({1});
      final h = await PrivacyHarness.open(profile: profile);
      h.controller.select(RankingVisibility.displayName);

      expect(await h.controller.save(), isFalse);
      expect(h.data.saveFailed, isTrue);
      expect(h.data.saving, isFalse);
      expect(h.data.selected, RankingVisibility.displayName, reason: 'kept');
      expect(h.data.saved, RankingVisibility.nickname, reason: 'not stored');
      expect(profile.saved, isEmpty);
    });

    test(
      'a new save after a failure tries again, and can go through',
      () async {
        final profile = StubProfile()..beforeSave = failSaves({1});
        final h = await PrivacyHarness.open(profile: profile);
        h.controller.select(RankingVisibility.displayName);
        expect(await h.controller.save(), isFalse);

        expect(await h.controller.save(), isTrue);
        expect(h.data.saveFailed, isFalse);
        expect(h.data.saved, RankingVisibility.displayName);
        expect(profile.attempts, [
          RankingVisibility.displayName,
          RankingVisibility.displayName,
        ]);
        expect(profile.saved, [RankingVisibility.displayName]);
      },
    );

    test('the choice already saved is not stored again', () async {
      final profile = StubProfile();
      final h = await PrivacyHarness.open(profile: profile);
      expect(await h.controller.save(), isTrue);
      expect(profile.attempts, isEmpty);

      h.controller.select(RankingVisibility.anonymous);
      h.controller.select(RankingVisibility.nickname);
      expect(await h.controller.save(), isTrue);
      expect(profile.attempts, isEmpty);
    });

    test('saving does nothing before the data is in', () async {
      final gate = Completer<void>();
      final profile = StubProfile()..beforeFetchVisibility = () => gate.future;
      final h = await PrivacyHarness.open(profile: profile);
      expect(await h.controller.save(), isFalse);
      expect(profile.attempts, isEmpty);
      gate.complete();
      await pumpEventQueue();
    });

    test(
      'a saved choice is what the sheet shows when it opens again',
      () async {
        final profile = StubProfile();
        final h = await PrivacyHarness.open(profile: profile);
        h.controller.select(RankingVisibility.anonymous);
        await h.controller.save();
        h.leave();
        await pumpEventQueue();
        expect(h.exists, isFalse);

        final again = h.container.listen(
          rankingPrivacyControllerProvider(sampleQuizId),
          (_, _) {},
        );
        await pumpEventQueue();
        expect(again.read().requireValue.selected, RankingVisibility.anonymous);
        expect(again.read().requireValue.saved, RankingVisibility.anonymous);
      },
    );
  });

  group('RankingPrivacyController: the leaderboard behind it', () {
    /// A container holding both controllers, the way the results page and its
    /// sheet do.
    Future<(ProviderContainer, StubLeaderboard, StubProfile)> bothOpen({
      bool leaderboardOpen = true,
    }) async {
      final leaderboard = StubLeaderboard();
      final profile = StubProfile();
      final container = newContainer(
        leaderboard: leaderboard,
        profile: profile,
      );
      if (leaderboardOpen) {
        container.listen(resultsLeaderboardProvider(sampleQuizId), (_, _) {});
      }
      container.listen(
        rankingPrivacyControllerProvider(sampleQuizId),
        (_, _) {},
      );
      await pumpEventQueue();
      return (container, leaderboard, profile);
    }

    test('a save that went through fetches the rows again', () async {
      final (container, leaderboard, _) = await bothOpen();
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
      await container
          .read(resultsLeaderboardProvider(sampleQuizId).notifier)
          .selectScope(LeaderboardScope.link);

      final privacy = container.read(
        rankingPrivacyControllerProvider(sampleQuizId).notifier,
      )..select(RankingVisibility.anonymous);
      expect(await privacy.save(), isTrue);
      await pumpEventQueue();

      // Under the chip the user has chosen, and not as a first load.
      expect(leaderboard.scopes, [
        LeaderboardScope.friend,
        LeaderboardScope.link,
        LeaderboardScope.link,
      ]);
      expect(
        container.read(resultsLeaderboardProvider(sampleQuizId)).scope,
        LeaderboardScope.link,
      );
    });

    test('a save that failed fetches nothing', () async {
      final (container, leaderboard, profile) = await bothOpen();
      profile.beforeSave = failSaves({1});
      final privacy = container.read(
        rankingPrivacyControllerProvider(sampleQuizId).notifier,
      )..select(RankingVisibility.anonymous);
      expect(await privacy.save(), isFalse);
      await pumpEventQueue();
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
    });

    test('a save of nothing new fetches nothing', () async {
      final (container, leaderboard, _) = await bothOpen();
      final privacy = container.read(
        rankingPrivacyControllerProvider(sampleQuizId).notifier,
      );
      expect(await privacy.save(), isTrue);
      await pumpEventQueue();
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
    });

    test('a leaderboard that is not open is not opened by a save', () async {
      final (container, leaderboard, profile) = await bothOpen(
        leaderboardOpen: false,
      );
      final privacy = container.read(
        rankingPrivacyControllerProvider(sampleQuizId).notifier,
      )..select(RankingVisibility.displayName);
      expect(await privacy.save(), isTrue);
      await pumpEventQueue();
      expect(profile.saved, [RankingVisibility.displayName]);
      expect(leaderboard.scopes, isEmpty);
      expect(
        container.read(resultsLeaderboardProvider(sampleQuizId).exists),
        isFalse,
      );
    });

    test('the save of another quiz page does not refresh this one', () async {
      final (container, leaderboard, _) = await bothOpen();
      container.listen(rankingPrivacyControllerProvider('other'), (_, _) {});
      await pumpEventQueue();
      final privacy = container.read(
        rankingPrivacyControllerProvider('other').notifier,
      )..select(RankingVisibility.anonymous);
      await privacy.save();
      await pumpEventQueue();
      expect(leaderboard.scopes, [LeaderboardScope.friend]);
    });

    test(
      'the save finishes when the sheet is dragged away meanwhile',
      () async {
        final gate = Completer<void>();
        final leaderboard = StubLeaderboard();
        final profile = StubProfile()..beforeSave = (_) => gate.future;
        final container = newContainer(
          leaderboard: leaderboard,
          profile: profile,
        );
        container.listen(resultsLeaderboardProvider(sampleQuizId), (_, _) {});
        final sheet = container.listen(
          rankingPrivacyControllerProvider(sampleQuizId),
          (_, _) {},
        );
        await pumpEventQueue();
        final privacy = container.read(
          rankingPrivacyControllerProvider(sampleQuizId).notifier,
        )..select(RankingVisibility.anonymous);
        final saving = privacy.save();

        sheet.close(); // the sheet is gone, the save is not
        await pumpEventQueue();
        expect(
          container.read(rankingPrivacyControllerProvider(sampleQuizId).exists),
          isTrue,
          reason: 'kept alive while it saves',
        );

        gate.complete();
        expect(await saving, isTrue);
        await pumpEventQueue();
        expect(profile.saved, [RankingVisibility.anonymous]);
        expect(leaderboard.scopes, hasLength(2), reason: 'the rows follow');
        expect(
          container.read(rankingPrivacyControllerProvider(sampleQuizId).exists),
          isFalse,
          reason: 'and it goes once it is done',
        );
      },
    );
  });
}
