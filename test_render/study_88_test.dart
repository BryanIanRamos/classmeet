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
  testWidgets('88 reader mind map', (tester) async {
    // Figma's map is a picture; the render draws it from the sample map.
    await renderScreen(
      tester,
      'study/88_reader_mind_map',
      const ReaderScreen(materialId: 'week-1', tab: 'visual'),
      overrides: _instant,
    );
  });
}
