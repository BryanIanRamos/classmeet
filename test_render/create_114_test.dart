import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_source_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('114 quiz source', (tester) async {
    await renderScreen(
      tester,
      'create/114_quiz_source',
      const QuizSourceScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
  });
}
