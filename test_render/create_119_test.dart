import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/core/router/create_sheet_overlay.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/study_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The Study tab with the Create overlay open, as `AppShell` lays it out: the
/// scrim and the sheet over the tab content, the bottom nav below it with its
/// "x" (no tab selected).
class _SheetInShell extends StatelessWidget {
  const _SheetInShell();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: Stack(
                children: [
                  const Positioned.fill(child: StudyScreen()),
                  Positioned.fill(
                    child: CreateSheetOverlay(open: true, onClose: () {}),
                  ),
                ],
              ),
            ),
          ),
          AppBottomNav(
            currentIndex: 1,
            onTabSelected: (_) {},
            createOpen: true,
            onCreatePressed: () {},
          ),
        ],
      ),
    );
  }
}

/// The design's "Good evening".
final _evening = DateTime(2026, 11, 24, 19, 30);

/// The frame is 1086 tall, taller than the harness's 870.
const _frameHeight = 1086.0;

void main() {
  testWidgets('119 create sheet', (tester) async {
    // The frame draws Flashcards in its pressed look (Sage-500, white
    // content): hold a finger on it, as a user would, for the capture. The
    // next size's fresh tree ends the gesture.
    await renderScreen(
      tester,
      'create/119_create_sheet',
      const _SheetInShell(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        clockProvider.overrideWithValue(() => _evening),
      ],
      prepare: (tester) async {
        final view = tester.view;
        // The 428 render takes the frame's height; 360 keeps a phone's.
        if ((view.physicalSize.width / view.devicePixelRatio).round() == 428) {
          view.physicalSize = const Size(428, _frameHeight) * 2;
        }
        await tester.pump();
        await tester.startGesture(
          tester.getCenter(
            find.byKey(const ValueKey('create-tool-flashcards')),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));
      },
    );
  });
}
