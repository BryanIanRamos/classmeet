import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

final List<Override> _instant = [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
];

void main() {
  testWidgets('87 reviewer reader', (tester) async {
    // Frame 87 shows the toolbar over the highlighted sentence: pick it.
    // The sample text of 1.1 and 1.2 is a little shorter than the design's.
    await renderScreen(
      tester,
      'study/87_reviewer_reader',
      const ReaderScreen(materialId: 'week-1'),
      overrides: _instant,
      prepare: (tester) async {
        await tester.tapOnText(
          find.textRange.ofSubstring('input–process–output cycle.'),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
