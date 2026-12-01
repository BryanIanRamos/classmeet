import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/presentation/screens/create_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('121 create screen', (tester) async {
    // The frame draws Flashcards in its pressed look (Sage-500, white
    // content): hold a finger on it, as a user would, for the capture. The
    // next size's fresh tree ends the gesture.
    await renderScreen(
      tester,
      'create/121_create_screen',
      const CreateScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true, // the frame is 944 tall; 360 needs the same room
      prepare: (tester) async {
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
