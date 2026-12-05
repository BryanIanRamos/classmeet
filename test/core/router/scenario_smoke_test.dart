import 'package:classmeet/core/router/not_found_screen.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'router_test_helpers.dart';

/// Every app path in the tightest layout the app supports (a 360×640 phone
/// with text at ×1.3), on the sample, the empty and the error data: each one
/// opens its screen without an exception (a layout overflow is one) and
/// without landing on the not-found screen.
///
/// The screens' own tests check what each state says and does; this sweep
/// makes sure no path breaks in any of the three scenarios (9.3, 9.4).
void main() {
  const phone = Size(360, 640);
  const largeText = 1.3;

  for (final scenario in FakeScenario.values) {
    testWidgets(
      'every path opens at 360×640 with text ×1.3 on the ${scenario.name} data',
      (tester) async {
        tester.view.physicalSize = phone * tester.view.devicePixelRatio;
        addTearDown(tester.view.resetPhysicalSize);
        tester.platformDispatcher.textScaleFactorTestValue = largeText;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final container = await pumpApp(
          tester,
          config: FakeConfig(scenario: scenario, latency: Duration.zero),
        );
        // The layout really is the small phone with large text.
        final media = MediaQuery.of(
          tester.element(find.byType(Navigator).first),
        );
        expect(media.size, phone);
        expect(media.textScaler.scale(10), closeTo(13, 0.001));
        var visited = 0;
        for (final path in allPaths) {
          await goTo(tester, container, path);
          expect(tester.takeException(), isNull, reason: path);
          expect(find.byType(NotFoundScreen), findsNothing, reason: path);
          visited++;
        }
        expect(visited, allPaths.length);
      },
    );
  }
}
