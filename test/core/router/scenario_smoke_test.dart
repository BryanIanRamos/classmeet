import 'package:classmeet/core/router/not_found_screen.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'router_test_helpers.dart';

/// Every app path in the tightest layout the app supports (360 wide, text at
/// ×1.3, the app's own fonts), on the sample, the empty and the error data:
/// each one opens its screen without an exception (a layout overflow is one)
/// and without landing on the not-found screen.
///
/// Two heights: a 640 tall phone, and a 3200 tall view that lays out the
/// whole of each scrolling page (a list builds only what is on screen, so a
/// card below the fold would otherwise never be measured).
///
/// The screens' own tests check what each state says and does; this sweep
/// makes sure no path breaks in any of the three scenarios (9.3, 9.4).
void main() {
  setUpAll(loadAppFonts);

  const phones = [Size(360, 640), Size(360, 3200)];
  const largeText = 1.3;

  for (final phone in phones) {
    for (final scenario in FakeScenario.values) {
      final size = '${phone.width.toInt()}×${phone.height.toInt()}';
      testWidgets(
        'every path opens at $size with text ×1.3 on the ${scenario.name} '
        'data',
        (tester) async {
          tester.view.physicalSize = phone * tester.view.devicePixelRatio;
          addTearDown(tester.view.resetPhysicalSize);
          tester.platformDispatcher.textScaleFactorTestValue = largeText;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final container = await pumpApp(
            tester,
            config: FakeConfig(scenario: scenario, latency: Duration.zero),
          );
          // The layout really is the phone asked for, with large text.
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
}
