import 'package:classmeet/core/router/not_found_screen.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/core/router/router_test_helpers.dart';

/// Every app path on a real device (6.10, 7.7, 8.10 device checks): the
/// engine, the bundled fonts and the platform's image codecs (the WebP art)
/// are the phone's. Each path opens without an exception and without the
/// not-found screen, on the sample data.
///
/// Run: `flutter test integration_test -d emulator-5554` (set the width
/// first with `adb shell wm density 480` for 360 dp or `404` for 428 dp,
/// and `wm density reset` after).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every path opens on the device', (tester) async {
    final container = await pumpApp(tester, config: FakeConfig.instant);
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    debugPrint('Device width: ${width.toStringAsFixed(1)} dp');
    for (final path in allPaths) {
      await goTo(tester, container, path);
      expect(tester.takeException(), isNull, reason: path);
      expect(find.byType(NotFoundScreen), findsNothing, reason: path);
    }
  });
}
