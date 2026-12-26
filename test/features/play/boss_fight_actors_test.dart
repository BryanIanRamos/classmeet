import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_actors.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_arena.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_backdrop.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_fighters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

/// The animated Boss Fight characters (D-38). The tests that play the real
/// file need Rive's library for the host; without it they are skipped:
/// `dart run rive_native:setup --platform windows` (or `linux`).

const _noLibrary = 'no Rive library: dart run rive_native:setup';

rive.File? _file;

Future<void> _pump(
  WidgetTester tester,
  BossFightArena arena, {
  bool reduceMotion = false,
  Future<rive.File?> Function()? art,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      // The owls' looks load from the fakes (D-44).
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      bossFightArtProvider.overrideWith((_) => art?.call() ?? _file),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: arena),
      ),
    ),
  ),
);

/// Runs [ms] milliseconds at about 60 frames a second.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 10) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

BossFightArena _arena({
  BossFightEnemy enemy = BossFightEnemy.fibSprite,
  int mine = 5,
  int hearts = 3,
  int strikes = 0,
  BossFightAttacker? by,
  BossFightOutcome? outcome,
  bool armored = false,
  bool shielded = false,
}) => BossFightArena(
  playerHearts: mine,
  enemy: enemy,
  enemyHearts: hearts,
  enemyMax: 3,
  strikes: strikes,
  attacker: by,
  outcome: outcome,
  armored: armored,
  shielded: shielded,
);

BossFightActor _actor(WidgetTester tester, Key side) => tester.widget(
  find.descendant(of: find.byKey(side), matching: find.byType(BossFightActor)),
);

BossFightActor _hero(WidgetTester tester) =>
    _actor(tester, BossFightArena.playerKey);

BossFightActor _foe(WidgetTester tester) =>
    _actor(tester, BossFightArena.enemyKey);

double _left(WidgetTester tester, Key side) => tester
    .getTopLeft(
      find.descendant(
        of: find.byKey(side),
        matching: find.byType(BossFightActor),
      ),
    )
    .dx;

final _damage = find.text(BossFightArena.damageText);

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

  /// A test that needs the real file.
  void testArt(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        if (_file == null) return markTestSkipped(_noLibrary);
        await body(tester);
      });

  group('BossFightStrike', () {
    for (final strike in BossFightStrike.values) {
      test('${strike.name}: starts and ends at home, is there for each '
          'blow', () {
        expect(strike.reachAt(0), 0);
        expect(strike.reachAt(strike.total.inMilliseconds.toDouble()), 0);
        for (final blow in strike.blows) {
          expect(strike.reachAt(blow.toDouble()), 1);
        }
      });
    }
  });

  testArt('the file has every character, with its moves and poses', (
    tester,
  ) async {
    for (final character in BossFightCharacter.values) {
      final artboard = _file!.artboard(character.artboard);
      expect(artboard, isNotNull, reason: character.artboard);
      expect(artboard!.defaultStateMachine(), isNotNull);
      final model = _file!.defaultArtboardViewModel(artboard);
      final names = [for (final p in model!.properties) p.name];
      expect(
        names,
        unorderedEquals([
          for (final move in character.moves) move.name,
          'defeated',
          ?character.guard,
          if (character == BossFightCharacter.hero) ...[
            'victory',
            // What it wears (D-44).
            'featherBase',
            'featherLight',
            'featherMid',
            'featherDark',
            'accent',
            'hat',
            'glasses',
            'neckwear',
            // Summit Climb poses and face (D-49).
            'climbing',
            'slipping',
            'hanging',
            'expression',
          ],
        ]),
        reason: character.artboard,
      );
    }
  });

  testArt('the app loads the file from its assets', (tester) async {
    final container = ProviderContainer(
      overrides: [bossFightArtProvider.overrideWith(loadBossFightArt)],
    );
    addTearDown(container.dispose);
    final file = await tester.runAsync(
      () => container.read(bossFightArtProvider.future),
    );
    expect(file, isNotNull);
  });

  testWidgets('without the file the plain shapes fight', (tester) async {
    await _pump(tester, _arena(), art: () async => null);
    // Loading: an empty stage, not shapes that are swapped a moment later.
    expect(find.byType(BossFightHero), findsNothing);
    await tester.pump();
    expect(find.byType(BossFightHero), findsOneWidget);
    expect(find.byType(BossFightFoe), findsOneWidget);
    expect(find.byType(BossFightActors), findsNothing);
  });

  testArt('each enemy is its own character, facing the owl', (tester) async {
    for (final enemy in BossFightEnemy.values) {
      await _pump(tester, _arena(enemy: enemy));
      await _run(tester, 100);
      expect(find.byType(BossFightHero), findsNothing);
      expect(_hero(tester).character, BossFightCharacter.hero);
      expect(_foe(tester).character, BossFightCharacter.of(enemy));
      expect(tester.takeException(), isNull);
    }
  });

  testArt('an attack crosses over, hurts, and goes back', (tester) async {
    await _pump(tester, _arena());
    final home = _left(tester, BossFightArena.playerKey);
    await _pump(
      tester,
      _arena(
        hearts: 2,
        strikes: 1,
        by: BossFightAttacker.player,
        outcome: const BossFightOutcome(right: true, damage: 1),
      ),
    );
    await _run(tester, 100);
    expect(_damage, findsNothing);
    await _run(tester, 250);
    expect(_left(tester, BossFightArena.playerKey), greaterThan(home + 50));
    expect(_damage, findsOneWidget);
    await _run(tester, 1000);
    expect(_left(tester, BossFightArena.playerKey), home);
    expect(_damage, findsNothing);
  });

  testArt('a Power strike breaks the armor first, then takes a heart', (
    tester,
  ) async {
    await _pump(tester, _arena(armored: true));
    expect(_foe(tester).guarded, isTrue);
    await _pump(
      tester,
      _arena(
        hearts: 2,
        strikes: 1,
        by: BossFightAttacker.player,
        outcome: const BossFightOutcome(
          right: true,
          damage: 1,
          armorBroken: true,
          powered: true,
        ),
      ),
    );
    await _run(tester, 400);
    expect(_foe(tester).guarded, isTrue);
    await _run(tester, 200);
    expect(_foe(tester).guarded, isFalse);
    expect(_damage, findsNothing);
    await _run(tester, 300);
    expect(_damage, findsOneWidget);
  });

  testArt('an enemy falls at the last blow, then the owl cheers', (
    tester,
  ) async {
    await _pump(tester, _arena(hearts: 1));
    await _pump(
      tester,
      _arena(
        hearts: 0,
        strikes: 1,
        by: BossFightAttacker.player,
        outcome: const BossFightOutcome(right: true, damage: 1),
      ),
    );
    await _run(tester, 200);
    expect(_foe(tester).defeated, isFalse);
    await _run(tester, 150);
    expect(_foe(tester).defeated, isTrue);
    expect(_hero(tester).victory, isFalse);
    await _run(tester, 800);
    expect(_hero(tester).victory, isTrue);
  });

  testArt('a shield holds until the blow, and costs no heart', (tester) async {
    await _pump(tester, _arena(shielded: true));
    await _pump(
      tester,
      _arena(
        strikes: 1,
        by: BossFightAttacker.enemy,
        outcome: const BossFightOutcome(right: false, shielded: true),
      ),
    );
    await _run(tester, 300);
    expect(_hero(tester).guarded, isTrue);
    await _run(tester, 200);
    expect(_hero(tester).guarded, isFalse);
    expect(_damage, findsNothing);
  });

  testArt('going on at once ends the attack in the right pose', (tester) async {
    await _pump(tester, _arena(armored: true));
    await _pump(
      tester,
      _arena(
        strikes: 1,
        by: BossFightAttacker.player,
        outcome: const BossFightOutcome(
          right: true,
          armorBroken: true,
          switchedTo: QuestionType.trueOrFalse,
        ),
      ),
    );
    await _run(tester, 100);
    // "Continue": the next round, no outcome.
    await _pump(tester, _arena(strikes: 1));
    expect(_foe(tester).guarded, isFalse);
    await _run(tester, 1500);
    expect(tester.takeException(), isNull);
  });

  testArt('with reduced motion only the poses change', (tester) async {
    await _pump(tester, _arena(hearts: 1), reduceMotion: true);
    final home = _left(tester, BossFightArena.playerKey);
    await _pump(
      tester,
      _arena(
        hearts: 0,
        strikes: 1,
        by: BossFightAttacker.player,
        outcome: const BossFightOutcome(right: true, damage: 1),
      ),
      reduceMotion: true,
    );
    expect(_foe(tester).defeated, isTrue);
    expect(_hero(tester).victory, isTrue);
    // Nothing moves, so it settles.
    await tester.pumpAndSettle();
    expect(_left(tester, BossFightArena.playerKey), home);
    expect(_damage, findsNothing);
  });

  testArt('a duel is owl against owl, and a tick does not cut a hit', (
    tester,
  ) async {
    BossFightArena duel({int mine = 5, int strikes = 0}) => BossFightArena.duel(
      playerHearts: mine,
      rivalName: 'Mika',
      rivalHearts: 5,
      strikes: strikes,
      attacker: strikes == 0 ? null : BossFightAttacker.enemy,
    );
    await _pump(tester, duel());
    expect(_foe(tester).character, BossFightCharacter.hero);
    final home = _left(tester, BossFightArena.enemyKey);
    await _pump(tester, duel(mine: 4, strikes: 1));
    await _run(tester, 200);
    await _pump(tester, duel(mine: 4, strikes: 1));
    await _run(tester, 150);
    expect(_left(tester, BossFightArena.enemyKey), lessThan(home - 50));
    expect(_damage, findsOneWidget);
  });

  group('BossFightBackdrop', () {
    test('each enemy has its own scene, and the 1v1 the stage', () {
      final scenes = {
        for (final enemy in BossFightEnemy.values) BossFightBackdrop.of(enemy),
      };
      expect(scenes, hasLength(BossFightEnemy.values.length));
      expect(scenes, isNot(contains(BossFightBackdrop.stage)));
      expect(BossFightBackdrop.of(null), BossFightBackdrop.stage);
      expect(
        BossFightBackdrop.of(BossFightEnemy.examWarden),
        BossFightBackdrop.hall,
      );
    });

    testArt('the file has every scene, each with its loop', (tester) async {
      for (final backdrop in BossFightBackdrop.values) {
        final artboard = _file!.artboard(backdrop.artboard);
        expect(artboard, isNotNull, reason: backdrop.artboard);
        expect(artboard!.width, 800, reason: backdrop.artboard);
        expect(artboard.height, 440, reason: backdrop.artboard);
        final machine = artboard.defaultStateMachine();
        expect(machine, isNotNull, reason: backdrop.artboard);
        machine!.dispose();
        artboard.dispose();
      }
    });

    test('each scene lights the fighters: daylight as drawn, the dark '
        'scenes darker, and a shadow everywhere', () {
      expect(BossFightBackdrop.meadow.light.filter, isNull);
      for (final backdrop in BossFightBackdrop.values) {
        expect(backdrop.light.shadow, greaterThan(0), reason: '$backdrop');
      }
      for (final dark in [BossFightBackdrop.marsh, BossFightBackdrop.hall]) {
        final light = dark.light;
        // The tint takes some of every channel away: darker, and bluer.
        final kept = 1 - light.strength + light.strength * light.tint!.r;
        expect(kept, lessThan(0.85), reason: '$dark');
        expect(light.tint!.b, greaterThan(light.tint!.r), reason: '$dark');
      }
      expect(
        BossFightBackdrop.quarry.light.tint!.r,
        greaterThan(BossFightBackdrop.quarry.light.tint!.b),
      );
    });

    test('the torches light the sides facing each other', () {
      final light = BossFightBackdrop.hall.light;
      expect(light.glowStart(onLeft: true), Alignment.centerRight);
      expect(light.glowStart(onLeft: false), Alignment.centerLeft);
    });

    testWidgets('without the file the drawn meadow stays', (tester) async {
      await _pump(tester, _arena(), art: () async => null);
      await tester.pump();
      expect(find.byType(BossFightBackdropArt), findsNothing);
    });

    testArt('the arena puts up the scene of its enemy', (tester) async {
      for (final enemy in BossFightEnemy.values) {
        await _pump(tester, _arena(enemy: enemy));
        await _run(tester, 100);
        final art = tester.widget<BossFightBackdropArt>(
          find.byType(BossFightBackdropArt),
        );
        expect(art.backdrop, BossFightBackdrop.of(enemy));
        expect(art.animate, isTrue);
        // Both fighters stand in its light, each on a shadow.
        final lit = tester.widgetList<BossFightLit>(find.byType(BossFightLit));
        expect(lit, hasLength(2));
        for (final fighter in lit) {
          expect(fighter.light, same(BossFightBackdrop.of(enemy).light));
        }
        expect(find.byType(BossFightFootShadow), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      }
    });

    testArt('the 1v1 has the stage, and reduced motion holds it still', (
      tester,
    ) async {
      await _pump(
        tester,
        const BossFightArena.duel(
          playerHearts: 5,
          rivalName: 'Mika',
          rivalHearts: 5,
          strikes: 0,
          attacker: null,
        ),
        reduceMotion: true,
      );
      await _run(tester, 100);
      final art = tester.widget<BossFightBackdropArt>(
        find.byType(BossFightBackdropArt),
      );
      expect(art.backdrop, BossFightBackdrop.stage);
      expect(art.animate, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
