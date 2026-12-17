import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_quiz_types.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// A tab root inside the shell's chrome, as `AppShell` lays it out: the
/// screen above the bottom nav, which takes the bottom inset.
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
            currentIndex: 2, // Play
            onTabSelected: (_) {},
            createOpen: false,
            onCreatePressed: () {},
          ),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('122 play hub', (tester) async {
    await renderScreen(
      tester,
      'play/122_play_hub',
      const _InShell(PlayHubScreen()),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true, // the frame is 1302 tall
    );
  });

  // The quiz types' sheets (D-37, no Figma frame).
  for (final choice in PlayHubChoice.values) {
    testWidgets('122 play hub: the ${choice.label} sheet', (tester) async {
      await renderScreen(
        tester,
        'play-hub-v3/${choice.name}_sheet',
        const _InShell(PlayHubScreen()),
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
        prepare: (t) async {
          final card = find.byKey(PlayHubQuizTypes.cardKey(choice));
          await t.ensureVisible(card);
          await t.pumpAndSettle();
          await t.tap(card);
          await t.pumpAndSettle();
        },
      );
    });
  }
}
