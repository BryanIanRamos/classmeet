import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('123 quiz setup', (tester) async {
    await renderScreen(
      tester,
      'play/123_quiz_setup',
      const QuizSetupScreen(
        quizId: 'intro-computing',
        mode: GameMode.reviewerQuest,
      ),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true, // the frame is 1042 tall
      prepare: (tester) async {
        // The frame has every setting on.
        await tester.ensureVisible(find.byType(AppToggle).last);
        await tester.tap(find.byType(AppToggle).last);
        await tester.pumpAndSettle();
      },
    );
  });
}
