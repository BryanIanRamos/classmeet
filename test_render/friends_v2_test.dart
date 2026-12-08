import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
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

/// Friends and sharing v2 (Phase 22): the Friends tab (CF8) and Add friend
/// (CF9), on a Thursday morning.
void main() {
  final thursday = DateTime(2026, 11, 26, 9, 41);
  for (final (name, page) in <(String, Widget)>[
    ('bf-classes-friends/CF8_friends', const _InShell(FriendsScreen())),
    ('bf-classes-friends/CF9_add_friend', const AddFriendScreen()),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          clockProvider.overrideWithValue(() => thursday),
        ],
      );
    });
  }
}
