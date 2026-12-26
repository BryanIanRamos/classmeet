import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_art.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

/// A power-up card's picture (D-47): the Rive character and prop when the
/// file is loaded, the glyph otherwise. The tests with the real file need
/// Rive's library for the host (`dart run rive_native:setup`); without it
/// they are skipped.

const _noLibrary = 'no Rive library: dart run rive_native:setup';

rive.File? _file;

Future<void> _pump(
  WidgetTester tester,
  PlayArt art, {
  rive.File? file,
  bool solo = false,
  bool theirs = false,
  bool reduceMotion = false,
  BossFightEnemy? caster,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightArtProvider.overrideWith((_) => file),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: SizedBox.square(
              dimension: 240,
              child: PowerCardArt(
                art: art,
                tone: art.tone,
                solo: solo,
                theirs: theirs,
                caster: caster,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // The file's future, then a frame.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

BossFightActor _actor(WidgetTester tester) =>
    tester.widget(find.byType(BossFightActor));

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    try {
      if (!await rive.RiveNative.init()) return;
    } catch (_) {
      return;
    }
    _file = await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    );
  });

  void testArt(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        if (_file == null) return markTestSkipped(_noLibrary);
        await body(tester);
        // Stops the bob and the move's timer.
        await tester.pumpWidget(const SizedBox.shrink());
      });

  test('every art that has a character or a prop names a real one', () {
    for (final art in PlayArt.values) {
      final scene = PowerCardScene.of(art);
      expect(
        scene.character != null || scene.prop != null,
        isTrue,
        reason: '$art',
      );
      if (scene.move case final move?) {
        expect(scene.character!.moves, contains(move), reason: '$art');
      }
    }
  });

  test('each enemy casts its own spells on its card, with moves it knows', () {
    for (final enemy in BossFightEnemy.values) {
      for (final spell in enemy.spells) {
        final scene = PowerCardScene.of(PlayArt.ofEnemy(spell), by: enemy);
        final reason = '${enemy.name} casts ${spell.name}';
        expect(scene.character, BossFightCharacter.of(enemy), reason: reason);
        if (scene.move case final move?) {
          expect(scene.character!.moves, contains(move), reason: reason);
        }
      }
    }
  });

  test("a caster doesn't change the owl's own cards", () {
    expect(
      PowerCardScene.of(PlayArt.heal, by: BossFightEnemy.examWarden),
      PowerCardScene.of(PlayArt.heal),
    );
    expect(
      PowerCardScene.of(PlayArt.armor, by: BossFightEnemy.fibSprite),
      PowerCardScene.of(PlayArt.armor),
    );
  });

  testWidgets('without the file the glyph stands in', (tester) async {
    await _pump(tester, PlayArt.heal);
    expect(find.byIcon(PowerCardArt.glyphOf(PlayArt.heal)), findsOneWidget);
    expect(find.byType(PowerCardSceneView), findsNothing);
  });

  testArt('the owl casts with the prop beside it', (tester) async {
    await _pump(tester, PlayArt.heal, file: _file);
    expect(find.byIcon(PowerCardArt.glyphOf(PlayArt.heal)), findsNothing);
    expect(_actor(tester).character, BossFightCharacter.hero);
    expect(
      tester.widget<PropView>(find.byType(PropView)).artboard,
      'Prop Heart',
    );
    // The move plays once the card is up.
    await tester.pump(PowerCardSceneView.moveDelay);
    expect(tester.takeException(), isNull);
  });

  testArt('the shield card holds the owl behind its shield', (tester) async {
    await _pump(tester, PlayArt.shield, file: _file);
    expect(_actor(tester).guarded, isTrue);
  });

  testArt('an enemy spell shows the enemy', (tester) async {
    await _pump(tester, PlayArt.regenerate, file: _file, theirs: true);
    expect(_actor(tester).character, BossFightCharacter.muddleImp);
  });

  testArt('the boss casting Armor is the boss behind its armor', (
    tester,
  ) async {
    await _pump(
      tester,
      PlayArt.armor,
      file: _file,
      theirs: true,
      caster: BossFightEnemy.examWarden,
    );
    expect(_actor(tester).character, BossFightCharacter.examWarden);
    expect(_actor(tester).guarded, isTrue);
    expect(
      tester.widget<PropView>(find.byType(PropView)).artboard,
      'Prop Shield',
    );
  });

  testArt('a card the rival plays shows the prop alone', (tester) async {
    await _pump(tester, PlayArt.freeze, file: _file, theirs: true);
    expect(find.byType(BossFightActor), findsNothing);
    expect(
      tester.widget<PropView>(find.byType(PropView)).artboard,
      'Prop Snowflake',
    );
  });

  testArt('a strip without a prop keeps the glyph', (tester) async {
    await _pump(tester, PlayArt.silence, file: _file, solo: true);
    expect(find.byIcon(PowerCardArt.glyphOf(PlayArt.silence)), findsOneWidget);
    expect(find.byType(PowerCardSceneView), findsNothing);
  });

  testArt('with reduced motion the scene stands still', (tester) async {
    await _pump(tester, PlayArt.powerStrike, file: _file, reduceMotion: true);
    expect(_actor(tester).animate, isFalse);
    // Nothing is left ticking.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
