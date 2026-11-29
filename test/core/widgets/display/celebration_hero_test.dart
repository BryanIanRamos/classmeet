import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/core/widgets/display/celebration_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, double width, {Widget? overlay}) async {
  await tester.binding.setSurfaceSize(Size(width, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: CelebrationHero(
            owl: AppImages.createReadyOwl,
            owlOffset: const Offset(120, 55),
            overlay: overlay,
          ),
        ),
      ),
    ),
  );
}

Finder _image(AppImage image) =>
    find.byWidgetPredicate((w) => w is AppIllustration && w.image == image);

void main() {
  testWidgets('the art keeps its size and stays centred', (tester) async {
    await _pump(tester, 428);
    expect(tester.getSize(find.byType(CelebrationHero)), const Size(428, 235));
    expect(
      tester.getTopLeft(_image(AppImages.createReadyOwl)),
      const Offset(121, 55),
    );
    expect(
      tester.getTopLeft(_image(AppImages.createCelebrateCloudLeft)),
      const Offset(-85, 79),
    );
    expect(
      tester.getTopLeft(_image(AppImages.createCelebrateCloudRight)),
      const Offset(260.5, 101),
    );
  });

  for (final width in [320.0, 360.0, 600.0]) {
    testWidgets('fits $width wide', (tester) async {
      await _pump(tester, width);
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(_image(AppImages.createReadyOwl)).dx,
        (width - 426) / 2 + 120,
      );
    });
  }

  testWidgets('the overlay covers the art, under Ollie', (tester) async {
    await _pump(tester, 360, overlay: const SizedBox(key: ValueKey('overlay')));
    final rect = tester.getRect(find.byKey(const ValueKey('overlay')));
    expect(rect, const Rect.fromLTWH(-33, 0, 426, 235));
  });

  testWidgets('is hidden from screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, 428);
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });
}
