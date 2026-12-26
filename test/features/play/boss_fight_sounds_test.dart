import 'dart:math';

import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_actors.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show useSize;
import 'recording_sound_player.dart';

/// Boss Fight's sounds: which cue each step of the fight gives, and that
/// the screen plays them.

const _stage = BossFightStage(
  enemy: BossFightEnemy.fibSprite,
  mode: QuestionType.trueOrFalse,
  hearts: 3,
);
const _base = BossFightState(
  questions: [],
  stages: [_stage],
  enemyHearts: 3,
  phase: BossFightPhase.answering,
);

BossFightState _after(BossFightOutcome outcome, {int enemyHearts = 2}) =>
    _base.copyWith(
      strikes: 1,
      enemyHearts: enemyHearts,
      phase: outcome.right ? BossFightPhase.playerHit : BossFightPhase.enemyHit,
      outcome: outcome,
    );

/// The cues as (sound, milliseconds).
List<(AppSound, int)> _cues(
  BossFightState? before,
  BossFightState? after, {
  bool animate = true,
}) => [
  for (final cue in BossFightSounds.cuesOf(before, after, animate: animate))
    (cue.sound, cue.at.inMilliseconds),
];

void main() {
  group('BossFightSounds.cuesOf', () {
    final blow = BossFightStrike.hero.blows.single;
    final [first, second] = BossFightStrike.heroPower.blows;
    final enemyBlow = BossFightStrike.enemy.blows.single;

    test('a right answer chimes, then the blow lands', () {
      final after = _after(const BossFightOutcome(right: true, damage: 1));
      expect(_cues(_base, after), [
        (AppSound.correct, 0),
        (AppSound.hit, blow),
      ]);
      expect(_cues(_base, after, animate: false), [
        (AppSound.correct, 0),
        (AppSound.hit, 0),
      ]);
    });

    test('the final blow brings the enemy down', () {
      final after = _after(
        const BossFightOutcome(right: true, damage: 1),
        enemyHearts: 0,
      );
      expect(_cues(_base, after).last, (
        AppSound.enemyDown,
        blow + BossFightSounds.fallDelay.inMilliseconds,
      ));
    });

    test('Power strike hits twice; armor breaks on the first blow', () {
      expect(
        _cues(
          _base,
          _after(const BossFightOutcome(right: true, damage: 2, powered: true)),
        ),
        [
          (AppSound.correct, 0),
          (AppSound.hit, first),
          (AppSound.powerHit, second),
        ],
      );
      expect(
        _cues(
          _base,
          _after(
            const BossFightOutcome(
              right: true,
              damage: 1,
              powered: true,
              armorBroken: true,
            ),
          ),
        ),
        [
          (AppSound.correct, 0),
          (AppSound.armorBreak, first),
          (AppSound.powerHit, second),
        ],
      );
    });

    test('a wrong answer hurts, a shield clangs, time out rings', () {
      expect(
        _cues(_base, _after(const BossFightOutcome(right: false, taken: 1))),
        [(AppSound.wrong, 0), (AppSound.hurt, enemyBlow)],
      );
      expect(
        _cues(
          _base,
          _after(const BossFightOutcome(right: false, shielded: true)),
        ),
        [(AppSound.wrong, 0), (AppSound.guard, enemyBlow)],
      );
      expect(
        _cues(
          _base,
          _after(
            const BossFightOutcome(right: false, taken: 1, timedOut: true),
          ),
        ).first,
        (AppSound.timeUp, 0),
      );
    });

    test('spells: Heal heals, the others sparkle', () {
      expect(_cues(_base, _base.copyWith(casts: 1, shield: true)), [
        (AppSound.spellCast, 0),
      ]);
      expect(
        _cues(
          _base.copyWith(playerHearts: 2),
          _base.copyWith(casts: 1, playerHearts: 3),
        ),
        [(AppSound.heal, 0)],
      );
    });

    test('the Hourglass ticks only at the end', () {
      BossFightState at(int s) => _base.copyWith(secondsLeft: s);
      expect(_cues(at(7), at(6)), isEmpty);
      expect(_cues(at(6), at(5)), [(AppSound.tick, 0)]);
      expect(_cues(at(5), at(5)), isEmpty);
    });

    test('rounds, camp and the results', () {
      final hit = _after(const BossFightOutcome(right: true, damage: 1));
      BossFightState to(BossFightPhase phase) => hit.copyWith(phase: phase);
      expect(_cues(hit, to(BossFightPhase.answering)), [(AppSound.tap, 0)]);
      expect(
        _cues(
          hit,
          to(BossFightPhase.answering).copyWith(effect: EnemySpell.armor),
        ),
        [(AppSound.enemySpell, 0)],
      );
      expect(_cues(hit, to(BossFightPhase.camp).copyWith(healed: 1)), [
        (AppSound.heal, 0),
      ]);
      expect(_cues(hit, to(BossFightPhase.won)), [(AppSound.victory, 0)]);
      expect(_cues(hit, to(BossFightPhase.lost)), [(AppSound.defeat, 0)]);
      final won = to(BossFightPhase.won);
      expect(_cues(won, won.copyWith(rewardFailed: true)), isEmpty);
      expect(_cues(won, to(BossFightPhase.ready)), isEmpty);
      expect(_cues(null, _base), isEmpty);
    });

    test('typing makes no sound', () {
      expect(_cues(_base, _base.copyWith(typed: 'a')), isEmpty);
    });
  });

  group('BossFightScreen', () {
    const args = (quizId: 'intro-computing', level: BossFightLevel.normal);

    Future<RecordingSoundPlayer> open(
      WidgetTester tester, {
      Map<String, Object> saved = const {},
      bool intros = false,
    }) async {
      final player = RecordingSoundPlayer();
      useSize(tester, const Size(428, 926));
      await pumpHome(
        tester,
        location: Routes.bossFight(args.quizId),
        playIntros: intros,
        overrides: [
          soundPlayerProvider.overrideWithValue(player),
          devicePrefsProvider.overrideWithValue(MemoryDevicePrefs(saved)),
          bossFightRandomProvider.overrideWithValue(Random(7)),
          bossFightClockProvider.overrideWithValue(false),
          bossFightCardTimeProvider.overrideWithValue(null),
        ],
      );
      return player;
    }

    BossFightController ctl(WidgetTester tester) =>
        container(tester).read(bossFightControllerProvider(args).notifier);

    void answer(WidgetTester tester) {
      final round = container(
        tester,
      ).read(bossFightControllerProvider(args)).requireValue.round!;
      if (round.isTyped) {
        ctl(tester)
          ..type(round.answer)
          ..submit();
      } else {
        ctl(tester).answer(round.correctIndex);
      }
    }

    testWidgets('loads its sounds and plays them as the fight goes', (
      tester,
    ) async {
      final player = await open(tester);
      expect(player.loaded.toSet(), BossFightSounds.all.toSet());
      expect(player.played, isEmpty);

      await tester.tap(find.byKey(BossFightScreen.startKey));
      await tester.pumpAndSettle();
      expect(player.take(), hasLength(1));

      answer(tester);
      await tester.pump();
      expect(player.take(), [AppSound.correct]);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(player.take().first, AppSound.hit);
    });

    testWidgets('leaving mid-blow leaves no sound behind', (tester) async {
      final player = await open(tester);
      ctl(tester).start();
      await tester.pumpAndSettle();
      answer(tester);
      await tester.pump();
      player.take();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(player.played, isEmpty);
    });

    testWidgets('a power-up card pops', (tester) async {
      final player = await open(
        tester,
        intros: true,
        saved: {PrefKeys.playSeenGuides: 'bossFight'},
      );
      final fight = container(tester);
      ctl(tester).start();
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        if (player.played.contains(AppSound.cardPop)) break;
        if (fight.read(bossFightControllerProvider(args)).requireValue.phase !=
            BossFightPhase.answering) {
          break;
        }
        answer(tester);
        await tester.pumpAndSettle();
        ctl(tester).next();
        await tester.pumpAndSettle();
      }
      expect(player.played, contains(AppSound.cardPop));
    });

    testWidgets('silent when the setting is off', (tester) async {
      final player = await open(tester, saved: {PrefKeys.playSounds: false});
      ctl(tester).start();
      await tester.pumpAndSettle();
      answer(tester);
      await tester.pumpAndSettle();
      expect(player.loaded, isEmpty);
      expect(player.played, isEmpty);
    });
  });
}
