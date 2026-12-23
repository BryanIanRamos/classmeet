import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_customize_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('115 quiz customize', (tester) async {
    await renderScreen(
      tester,
      'create/115_quiz_customize',
      const QuizCustomizeScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true, // the frame is 1194 tall
    );
  });
}
