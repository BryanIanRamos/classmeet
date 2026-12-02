import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('127 mistake bank', (tester) async {
    await renderScreen(
      tester,
      'play/127_mistake_bank',
      const MistakeBankScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
  });
}
