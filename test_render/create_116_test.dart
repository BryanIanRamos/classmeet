import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/quiz_draft_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_preview_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('116 quiz preview', (tester) async {
    await renderScreen(
      tester,
      'create/116_quiz_preview',
      const QuizPreviewScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      prepare: (tester) async {
        // The frame previews Week 2 (INC-5).
        ProviderScope.containerOf(
          tester.element(find.byType(QuizPreviewScreen)),
        ).read(quizDraftProvider.notifier).selectSource('week-2');
        await tester.pumpAndSettle();
      },
    );
  });
}
