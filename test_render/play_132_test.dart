import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('132 quiz results', (tester) async {
    await renderScreen(
      tester,
      'play/132_quiz_results',
      // The sample run of the design: 16/20 after a 12/20.
      const QuizResultsScreen(attemptId: 'attempt-1'),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true, // the frame is 1143 tall
    );
  });
}
