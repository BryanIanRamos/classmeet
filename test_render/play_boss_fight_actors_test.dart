import 'dart:io' as io;
import 'dart:math';
import 'dart:ui' as ui;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_arena.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// Film strips of the animated Boss Fight arena (D-38): one row per moment,
/// one frame per time, to look at the timing by eye. Needs Rive's library
/// for the host (`dart run rive_native:setup --platform windows`); run with
/// `--enable-impeller` to draw as a phone does.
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

  testWidgets('boss fight: the screen with the characters', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/11_characters',
      const BossFightScreen(quizId: 'intro-computing'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightRandomProvider.overrideWith((_) => Random(3)),
        bossFightClockProvider.overrideWithValue(false),
        playIntrosProvider.overrideWithValue(false),
        bossFightArtProvider.overrideWith((_) => file),
      ],
      settle: false,
      prepare: (tester) async {
        await tester.tap(find.byKey(BossFightScreen.startKey));
        await tester.pump();
      },
    );
  });

  for (final width in [396.0, 328.0]) {
    testWidgets('boss fight actors at ${width.round()}', (tester) async {
      final strip = _Strip(tester, file, width);
      const sprite = BossFightEnemy.fibSprite;
      const imp = BossFightEnemy.muddleImp;
      const golem = BossFightEnemy.blankGolem;
      const boss = BossFightEnemy.examWarden;
      final waiting = _arena(enemy: sprite);
      await strip.row(
        waiting,
        _arena(
          enemy: sprite,
          hearts: 2,
          strikes: 1,
          by: BossFightAttacker.player,
          outcome: const BossFightOutcome(right: true, damage: 1),
        ),
      );
      await strip.row(
        waiting,
        _arena(
          enemy: sprite,
          mine: 4,
          strikes: 1,
          by: BossFightAttacker.enemy,
          outcome: const BossFightOutcome(right: false, taken: 1),
        ),
      );
      await strip.row(
        _arena(enemy: sprite, armored: true),
        _arena(
          enemy: sprite,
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
      await strip.row(
        _arena(enemy: imp, shielded: true),
        _arena(
          enemy: imp,
          strikes: 1,
          by: BossFightAttacker.enemy,
          outcome: const BossFightOutcome(
            right: false,
            shielded: true,
            regenerated: true,
          ),
        ),
      );
      await strip.row(
        _arena(enemy: golem),
        _arena(enemy: golem, spell: EnemySpell.silence),
      );
      await strip.row(
        _arena(enemy: golem),
        _arena(enemy: golem, intent: AppIcons.shieldCheck, casts: 1),
      );
      await strip.row(
        _arena(enemy: boss),
        _arena(
          enemy: boss,
          hearts: 2,
          strikes: 1,
          by: BossFightAttacker.player,
          outcome: const BossFightOutcome(
            right: true,
            damage: 1,
            switchedTo: QuestionType.trueOrFalse,
          ),
        ),
      );
      await strip.row(
        _arena(enemy: boss, hearts: 2),
        _arena(
          enemy: boss,
          hearts: 0,
          strikes: 1,
          by: BossFightAttacker.player,
          outcome: const BossFightOutcome(
            right: true,
            damage: 2,
            powered: true,
          ),
        ),
      );
      await strip.row(
        _arena(enemy: boss, mine: 1),
        _arena(
          enemy: boss,
          mine: 0,
          strikes: 1,
          by: BossFightAttacker.enemy,
          outcome: const BossFightOutcome(right: false, taken: 1),
        ),
      );
      await strip.row(
        _duel(),
        _duel(mine: 4, strikes: 1, by: BossFightAttacker.enemy),
      );
      await strip.write('boss-fight/actors@${width.round()}.png');
    });
  }
}

BossFightArena _arena({
  required BossFightEnemy enemy,
  int mine = 5,
  int hearts = 3,
  int strikes = 0,
  BossFightAttacker? by,
  BossFightOutcome? outcome,
  int casts = 0,
  EnemySpell? spell,
  IconData? intent,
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
  casts: casts,
  spell: spell,
  intent: intent,
  armored: armored,
  shielded: shielded,
);

BossFightArena _duel({int mine = 5, int strikes = 0, BossFightAttacker? by}) =>
    BossFightArena.duel(
      playerHearts: mine,
      rivalName: 'Mika',
      rivalHearts: 3,
      strikes: strikes,
      attacker: by,
    );

/// Collects the frames of each moment and writes them as one picture.
class _Strip {
  _Strip(this.tester, this.file, this.width);

  final WidgetTester tester;
  final rive.File file;
  final double width;
  final _rows = <List<ui.Image>>[];
  final _boundary = GlobalKey();

  /// When each frame is taken, in milliseconds after the change.
  static const _times = [0, 160, 300, 460, 620, 820, 1100, 1500, 2300];
  static const _frame = 20;
  static const _ratio = 1.5;

  /// [before] until it has settled, then what [after] does.
  Future<void> row(BossFightArena before, BossFightArena after) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await _show(before);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: _frame));
    }
    await _show(after);
    final frames = <ui.Image>[];
    var now = 0;
    for (final time in _times) {
      while (now < time) {
        await tester.pump(const Duration(milliseconds: _frame));
        now += _frame;
      }
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(_boundary),
      );
      frames.add(
        (await tester.runAsync(() => boundary.toImage(pixelRatio: _ratio)))!,
      );
    }
    expect(tester.takeException(), isNull);
    _rows.add(frames);
  }

  Future<void> _show(BossFightArena arena) => tester.pumpWidget(
    ProviderScope(
      overrides: [bossFightArtProvider.overrideWith((_) => file)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: _boundary,
              child: SizedBox(width: width, child: arena),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> write(String name) async {
    final cell = _rows.first.first;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final (y, row) in _rows.indexed) {
      for (final (x, image) in row.indexed) {
        final at = Offset(x * (cell.width + 8.0), y * (cell.height + 8.0));
        canvas.drawImage(image, at, Paint());
      }
    }
    await tester.runAsync(() async {
      final sheet = await recorder.endRecording().toImage(
        _times.length * (cell.width + 8),
        _rows.length * (cell.height + 8),
      );
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      io.File('$rendersDir/$name')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
    debugPrint('render  $rendersDir/$name');
  }
}
