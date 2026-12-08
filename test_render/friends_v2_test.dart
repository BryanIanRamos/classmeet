import 'dart:async';

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/group_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/creator_stats_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/group_room_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/share_quiz_sheet.dart';
import 'package:classmeet/features/play/presentation/screens/battle_lobby_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The Friends tab inside the shell's chrome, as `AppShell` lays it out.
class _InShell extends StatelessWidget {
  const _InShell(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: child,
            ),
          ),
          AppBottomNav(
            currentIndex: 3,
            onTabSelected: (_) {},
            createOpen: false,
            onCreatePressed: () {},
          ),
        ],
      ),
    );
  }
}

/// Friends and sharing v2 (Phase 22): the Friends tab (CF8), Add friend
/// (CF9), Shared with me (CF10), Groups (CF11), a group's room (CF12), the share sheet over the quiz setup (CF14)
/// the shared link preview (CF15), the battle lobby (CF13) and quiz
/// insights (CF16), on a Thursday morning.
void main() {
  final thursday = DateTime(2026, 11, 26, 9, 41);
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    clockProvider.overrideWithValue(() => thursday),
  ];
  for (final (name, page) in <(String, Widget)>[
    ('bf-classes-friends/CF8_friends', const _InShell(FriendsScreen())),
    ('bf-classes-friends/CF9_add_friend', const AddFriendScreen()),
    (
      'bf-classes-friends/CF10_shared_with_me',
      const _InShell(FriendsScreen(tab: FriendsScreen.sharedTab)),
    ),
    (
      'bf-classes-friends/CF11_groups',
      const _InShell(FriendsScreen(tab: FriendsScreen.groupsTab)),
    ),
    (
      'bf-classes-friends/CF12_group_room',
      const GroupRoomScreen(groupId: ite13SquadId),
    ),
    (
      'bf-classes-friends/CF13_quiz_battle_lobby',
      const BattleLobbyScreen(lobbyId: sampleBattleLobbyId),
    ),
    (
      'bf-classes-friends/CF16_creator_stats',
      const CreatorStatsScreen(quizId: sampleQuizId),
    ),
    (
      'bf-classes-friends/CF15_shared_link_preview',
      const SharedLinkScreen(code: sampleShareCode),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(tester, name, page, overrides: overrides);
    });
  }

  testWidgets('CF14 share options', (tester) async {
    await renderScreen(
      tester,
      'bf-classes-friends/CF14_share_options',
      const QuizSetupScreen(quizId: sampleQuizId),
      overrides: overrides,
      prepare: (tester) async {
        unawaited(
          showShareQuizSheet(
            tester.element(find.byType(QuizSetupScreen)),
            sampleQuizId,
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
