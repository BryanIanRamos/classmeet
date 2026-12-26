import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

final List<Override> _instant = [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
];

/// Code blocks in a reviewer (D-50: no Figma frame), @360 and @428.
void main() {
  testWidgets('reader with code blocks (stacks and queues)', (tester) async {
    await renderScreen(
      tester,
      'reader-code/01_stacks_queues',
      const ReaderScreen(materialId: 'data-structures-reviewer'),
      overrides: _instant,
    );
  });

  testWidgets('reader with a long code block (binary search)', (tester) async {
    await renderScreen(
      tester,
      'reader-code/02_binary_search',
      const ReaderScreen(materialId: 'data-structures-algorithms'),
      overrides: _instant,
    );
  });
}
