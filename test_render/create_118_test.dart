import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_ready_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('118 quiz ready', (tester) async {
    await renderScreen(
      tester,
      'create/118_quiz_ready',
      const QuizReadyScreen(quizId: 'new'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        createdQuizProvider('new').overrideWith(
          (ref) async => const Quiz(
            id: 'new',
            title: 'Week 2: Number Systems Quiz',
            classCode: 'ITE13',
            questionCount: 10,
            difficulty: Difficulty.mixed,
            isAiGenerated: true,
          ),
        ),
      ],
    );
  });
}
