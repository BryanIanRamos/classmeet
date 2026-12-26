import 'dart:io' as io;
import 'dart:ui' as ui;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

/// The Hero Owl's Summit Climb poses and faces (D-49), to check the Rive
/// file by eye: climbing, slipping, hanging, then three faces, as a film strip of
/// four moments (`design/renders/owl/climb_<ms>.png`). Needs Rive's library
/// for the host (`dart run rive_native:setup --platform windows`).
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

  testWidgets('owl climb poses and faces', (tester) async {
    const cell = 200.0;
    const look = OwlLook(feathers: OwlFeathers.forest, hat: OwlHat.beanie);
    final cells = <(String, bool, bool, bool, OwlExpression)>[
      ('climbing', true, false, false, OwlExpression.focused),
      ('slipping', false, true, false, OwlExpression.scared),
      ('hanging', false, false, true, OwlExpression.scared),
      ('worried', false, false, false, OwlExpression.worried),
      ('scared', false, false, false, OwlExpression.scared),
      ('happy', false, false, false, OwlExpression.happy),
    ];
    final boundary = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(3 * cell, 2 * cell + 40));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Material(
          color: Colors.white,
          child: RepaintBoundary(
            key: boundary,
            child: Wrap(
              children: [
                for (final (name, climbing, slipping, hanging, face) in cells)
                  SizedBox(
                    width: cell,
                    height: cell + 20,
                    child: Column(
                      children: [
                        Expanded(
                          child: BossFightActor(
                            file: file,
                            character: BossFightCharacter.hero,
                            look: look,
                            climbing: climbing,
                            slipping: slipping,
                            hanging: hanging,
                            expression: face,
                          ),
                        ),
                        Text(name),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    io.Directory('design/renders/owl').createSync(recursive: true);
    var elapsed = 0;
    for (final at in const [120, 300, 525, 750]) {
      while (elapsed < at) {
        await tester.pump(const Duration(milliseconds: 15));
        elapsed += 15;
      }
      final render = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundary),
      );
      final image = (await tester.runAsync(render.toImage))!;
      final bytes = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.png),
      ))!;
      io.File(
        'design/renders/owl/climb_$at.png',
      ).writeAsBytesSync(bytes.buffer.asUint8List());
    }
    expect(tester.takeException(), isNull);
  });
}
