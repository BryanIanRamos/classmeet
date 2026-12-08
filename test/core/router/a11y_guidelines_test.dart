import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'router_test_helpers.dart';

/// Every app path against Android's accessibility guidelines for what can
/// be tapped (13.3): each target at least 48 × 48, and each one labelled.
///
/// A path opens in its first state on the sample data; states behind a tap
/// (sheets, results) are left to the screens' own tests. Text contrast is
/// not checked here: the design's colours wait on the user (U-7).
void main() {
  setUpAll(loadAppFonts);

  for (final (name, phone, textScale) in [
    ('428 wide', const Size(428, 926), 1.0),
    ('360 wide with text ×1.3', const Size(360, 640), 1.3),
  ]) {
    testWidgets('every path: tap targets of 48 and labels, $name', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = phone * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final container = await pumpApp(tester, config: FakeConfig.instant);
      final failures = <String>[];
      for (final path in allPaths) {
        await goTo(tester, container, path);
        for (final guideline in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
        ]) {
          final result = await guideline.evaluate(tester);
          if (!result.passed) failures.add('$path\n${result.reason}');
        }
      }
      expect(failures, isEmpty, reason: failures.join('\n\n'));
      semantics.dispose();
    });
  }
}
