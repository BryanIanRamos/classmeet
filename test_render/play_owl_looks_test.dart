import 'dart:io' as io;
import 'dart:ui' as ui;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

/// The Hero Owl in each piece of D-44, one cell per look, to check the
/// Rive file's slots and colours by eye. Needs Rive's library for the host
/// (`dart run rive_native:setup --platform windows`); run with
/// `--enable-impeller`.
void main() {
  late rive.File file;
  setUpAll(() async {
    expect(
      await rive.RiveNative.init(),
      isNot(isA<rive.RiveNativeInitFailed>()),
    );
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  testWidgets('owl looks', (tester) async {
    const looks = [
      OwlLook.starter,
      OwlLook(
        feathers: OwlFeathers.forest,
        accent: OwlAccent.sky,
        hat: OwlHat.beanie,
        glasses: OwlGlasses.square,
        neckwear: OwlNeckwear.scarf,
      ),
      OwlLook(
        feathers: OwlFeathers.rose,
        accent: OwlAccent.violet,
        hat: OwlHat.wizard,
        glasses: OwlGlasses.starShades,
        neckwear: OwlNeckwear.medal,
      ),
      OwlLook(
        feathers: OwlFeathers.midnight,
        accent: OwlAccent.talon,
        hat: OwlHat.crown,
        neckwear: OwlNeckwear.bowTie,
      ),
      OwlLook(
        feathers: OwlFeathers.sunset,
        accent: OwlAccent.ember,
        hat: OwlHat.none,
        glasses: OwlGlasses.none,
        neckwear: OwlNeckwear.none,
      ),
      OwlLook(
        feathers: OwlFeathers.gold,
        accent: OwlAccent.sprout,
        hat: OwlHat.beanie,
        neckwear: OwlNeckwear.bowTie,
      ),
      OwlLook(feathers: OwlFeathers.berry, accent: OwlAccent.ember),
      OwlLook(feathers: OwlFeathers.slate, hat: OwlHat.wizard),
    ];
    final boundary = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(4 * 200, 2 * 200));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Material(
          color: Colors.white,
          child: RepaintBoundary(
            key: boundary,
            child: Wrap(
              children: [
                for (final look in looks)
                  SizedBox.square(
                    dimension: 200,
                    child: BossFightActor(
                      file: file,
                      character: BossFightCharacter.hero,
                      look: look,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final render = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(boundary),
    );
    final image = (await tester.runAsync(render.toImage))!;
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.png),
    ))!;
    io.Directory('design/renders/owl').createSync(recursive: true);
    io.File(
      'design/renders/owl/looks.png',
    ).writeAsBytesSync(bytes.buffer.asUint8List());
    expect(tester.takeException(), isNull);
  });
}
