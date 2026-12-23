import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('91 explain sheet', (tester) async {
    // The reader (87) with a sentence picked and "Explain" tapped.
    await renderScreen(
      tester,
      'study/91_explain_sheet',
      const ReaderScreen(materialId: 'week-1'),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      prepare: (tester) async {
        await tester.tapOnText(
          find.textRange.ofSubstring('input–process–output cycle.'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('reader-toolbar-explain')));
        await tester.pumpAndSettle();
      },
    );
  });
}
