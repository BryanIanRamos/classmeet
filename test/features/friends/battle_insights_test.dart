import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/group_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/creator_stats_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/friends_tab.dart';
import 'package:classmeet/features/play/presentation/screens/battle_lobby_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

/// Rooms whose people never answer (no timers left at the end).
FakeRushRoomRepository _rooms() => FakeRushRoomRepository(
  FakeConfig.instant,
  wait: (_) => Completer<void>().future,
);

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
final _lobby = Routes.battleLobby(sampleBattleLobbyId);
final _insights = Routes.quizInsights(sampleQuizId);

bool? _enabled(WidgetTester tester, String label) {
  final button = tester.widget<ButtonStyleButton>(
    find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    ),
  );
  return button.onPressed != null;
}

void main() {
  group('CF13 Quiz battle lobby', () {
    testWidgets('the line, the players, the settings and the buttons', (
      tester,
    ) async {
      await pumpFriends(tester, open: _lobby, realLobby: true);
      expect(find.text(BattleLobbyScreen.title), findsOneWidget);
      expect(find.text('ITE 13 · Week 1 to 4 · 15 questions'), findsOneWidget);
      for (final name in ['You', 'Ara', 'Eya']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text(BattleLobbyScreen.readyLabel), findsNWidgets(3));
      expect(find.text(BattleLobbyScreen.waitingLabel), findsOneWidget);
      expect(find.text('Invite sent to Joshua'), findsOneWidget);
      expect(find.text(BattleLobbyScreen.settingsTitle), findsOneWidget);
      for (final s in ['15 questions', '20 sec each', 'Mixed types']) {
        expect(find.text(s), findsOneWidget);
      }
      expect(find.text('Start battle (3 of 4 ready)'), findsOneWidget);
      expect(_enabled(tester, 'Start battle (3 of 4 ready)'), isTrue);
      expect(find.text(BattleLobbyScreen.needMoreNote), findsNothing);
      expect(
        find.text('Quiz Battle is one on one: you play Ara.'),
        findsOneWidget,
      );
    });

    testWidgets('Start opens a room with the rival invited', (tester) async {
      final rooms = _rooms();
      final router = await pumpFriends(
        tester,
        open: _lobby,
        realLobby: true,
        overrides: [rushRoomRepositoryProvider.overrideWithValue(rooms)],
      );
      await tester.tap(find.text('Start battle (3 of 4 ready)'));
      await tester.pumpAndSettle();
      final path = router.routerDelegate.currentConfiguration.uri.path;
      expect(path, startsWith('/play/rush-room/'));
      expect(find.byType(BattleLobbyScreen), findsNothing);
      final room = await rooms.watchRoom(path.split('/').last).first;
      expect(room.game, RoomGame.quizBattle);
      expect(room.quizId, sampleBattleLobby.quizId);
      expect(room.seatOf('ara-dela-cruz')?.state, RushSeatState.invited);
    });

    testWidgets("a room that can't open says so", (tester) async {
      await pumpFriends(
        tester,
        open: _lobby,
        realLobby: true,
        overrides: [
          rushRoomRepositoryProvider.overrideWithValue(
            FakeRushRoomRepository(
              const FakeConfig(
                scenario: FakeScenario.error,
                latency: Duration.zero,
              ),
            ),
          ),
        ],
      );
      await tester.tap(find.text('Start battle (3 of 4 ready)'));
      await tester.pumpAndSettle();
      expect(find.text(BattleLobbyScreen.startFailed), findsOneWidget);
      expect(find.byType(BattleLobbyScreen), findsOneWidget);
    });

    testWidgets('the invite copies', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpFriends(tester, open: _lobby, realLobby: true);
      await tester.tap(find.text(BattleLobbyScreen.inviteLabel));
      await tester.pumpAndSettle();
      expect(
        copied,
        'Join my quiz battle on ClassMeet: ITE 13 · Week 1 to 4, '
        '15 questions, 20 seconds each.',
      );
      expect(find.text(BattleLobbyScreen.copiedNote), findsOneWidget);
    });

    testWidgets('a fresh challenge can start with the friend invited', (
      tester,
    ) async {
      await pumpFriends(tester, realLobby: true);
      await tester.tap(find.text(FriendsTab.challengeLabel).first);
      await tester.pumpAndSettle();
      expect(find.byType(BattleLobbyScreen), findsOneWidget);
      expect(find.text('Invite sent to Ara'), findsOneWidget);
      expect(find.text('Start battle (1 of 2 ready)'), findsOneWidget);
      expect(_enabled(tester, 'Start battle (1 of 2 ready)'), isTrue);
      expect(find.text(BattleLobbyScreen.needMoreNote), findsNothing);
    });

    testWidgets('a failed lobby retries', (tester) async {
      await pumpFriends(
        tester,
        open: _lobby,
        realLobby: true,
        groups: ScriptedGroups(lobbyFailures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Start battle (3 of 4 ready)'), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: _lobby,
        realLobby: true,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('labels', () {
      expect(BattleLobbyScreen.settingsOf(csc120BattleLobby), [
        '10 questions',
        '30 sec each',
        'Mixed types',
      ]);
      expect(
        BattleLobbyScreen.lineOf(csc120BattleLobby),
        'CSC 120 · Loops and arrays · 10 questions',
      );
    });
  });

  group('CF16 Quiz insights', () {
    testWidgets('tiles, the card, the hardest questions and the toggle', (
      tester,
    ) async {
      await pumpFriends(tester, open: _insights);
      expect(find.text(CreatorStatsScreen.title), findsOneWidget);
      expect(find.text('Intro to Computing Quiz'), findsOneWidget);
      for (final text in [
        '128',
        'Plays',
        '71%',
        'Average',
        '88%',
        'Finished',
        'Your quiz helped 128 students review',
        '42 people found your comments helpful',
        'Q8 · Input vs output devices',
        '38% correct · 24 comments',
        'Q4 · RAM when the power is off',
        '45% correct · 9 comments',
        'Q9 · RAM vs storage',
        '52% correct · 6 comments',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      final toggle = tester.widget<AppToggle>(
        find.descendant(
          of: find.byKey(CreatorStatsScreen.rankingKey),
          matching: find.byType(AppToggle),
        ),
      );
      expect(toggle.value, isTrue);
      expect(find.text(CreatorStatsScreen.editLabel), findsOneWidget);
    });

    testWidgets('the ranking saves; a failed save flips back', (tester) async {
      final sharing = ScriptedSharing();
      await pumpFriends(tester, open: _insights, sharing: sharing);
      final toggle = find.descendant(
        of: find.byKey(CreatorStatsScreen.rankingKey),
        matching: find.byType(AppToggle),
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<AppToggle>(toggle).value, isFalse);
      expect(
        (await sharing.fetchShareSettings(sampleQuizId)).showRanking,
        isFalse,
      );
      sharing.failRanking = true;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<AppToggle>(toggle).value, isFalse);
      expect(find.text(CreatorStatsScreen.saveFailed), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
    });

    testWidgets('a hardest question opens its discussion; Edit is soon', (
      tester,
    ) async {
      await pumpFriends(tester, open: _insights);
      await tester.tap(find.text('Q8 · Input vs output devices'));
      await tester.pumpAndSettle();
      expect(find.byType(DiscussionSheet), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(DiscussionSheet), findsNothing);
      await tester.tap(find.text(CreatorStatsScreen.editLabel));
      await tester.pumpAndSettle();
      expect(stubOf('edit $sampleQuizId'), findsOneWidget);
    });

    testWidgets('a quiz nobody played', (tester) async {
      await pumpFriends(tester, open: _insights, config: _empty);
      expect(find.text(CreatorStatsScreen.noPlaysTitle), findsOneWidget);
      expect(find.text(CreatorStatsScreen.noPlaysLine), findsOneWidget);
      expect(find.text(CreatorStatsScreen.hardestTitle), findsNothing);
      expect(find.text('–'), findsNWidgets(2));
    });

    testWidgets('the setup bar opens insights', (tester) async {
      await pumpFriends(
        tester,
        open: Routes.quizSetup(sampleQuizId),
        realSetup: true,
      );
      await tester.tap(find.byKey(QuizSetupScreen.insightsKey));
      await tester.pumpAndSettle();
      expect(find.byType(CreatorStatsScreen), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: _insights,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('labels', () {
      final q = sampleCreatorStats.hardest.first;
      expect(
        CreatorStatsScreen.questionTitleOf(q),
        'Q8 · Input vs output devices',
      );
      expect(CreatorStatsScreen.percentOf(0.705), '71%');
      expect(
        CreatorStatsScreen.helpfulOf(1),
        '1 person found your comments helpful',
      );
      expect(
        CreatorStatsScreen.helpedOf(1),
        'Your quiz helped 1 student review',
      );
    });
  });
}
