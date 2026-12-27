import 'dart:math';

import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/streak_run_screen.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_run_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/semester_rush_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/streak_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_climb_sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'mistake_bank_test_helpers.dart' show useSize;
import 'question_test_helpers.dart';
import 'recording_sound_player.dart';

/// The games' screens load their sounds and play them. (Boss Fight, Quiz
/// Battle and the race are heard in their own tests.)

const _quiz = 'intro-computing';

Future<RecordingSoundPlayer> _open(
  WidgetTester tester,
  String location, {
  List<Override> overrides = const [],
  bool on = true,
}) async {
  final player = RecordingSoundPlayer();
  useSize(tester, const Size(428, 926));
  await pumpHome(
    tester,
    location: location,
    overrides: [
      soundPlayerProvider.overrideWithValue(player),
      devicePrefsProvider.overrideWithValue(
        MemoryDevicePrefs({if (!on) PrefKeys.playSounds: false}),
      ),
      streakRunClockProvider.overrideWithValue(false),
      summitClimbClockProvider.overrideWithValue(false),
      semesterRushClockProvider.overrideWithValue(false),
      ...overrides,
    ],
  );
  return player;
}

void main() {
  for (final on in [true, false]) {
    testWidgets('Streak Run, sounds ${on ? 'on' : 'off'}', (tester) async {
      final player = await _open(tester, Routes.streakRun(_quiz), on: on);
      expect(player.loaded.toSet(), on ? StreakSounds.all.toSet() : isEmpty);
      final provider = streakRunControllerProvider(_quiz);
      for (var i = 0; i < 3; i++) {
        final run = container(tester).read(provider).requireValue;
        container(
          tester,
        ).read(provider.notifier).answer(run.question.correctIndex);
        await tester.pump();
        await tester.pump(StreakRunScreen.feedbackDelay);
        await tester.pumpAndSettle();
      }
      expect(
        player.played,
        on ? [AppSound.correct, AppSound.streak2, AppSound.streak3] : isEmpty,
      );
    });
  }

  testWidgets('Summit Climb', (tester) async {
    final player = await _open(tester, Routes.summitClimb(_quiz));
    expect(player.loaded.toSet(), {...SummitClimbSounds.all, AppSound.cardPop});
    final provider = summitClimbControllerProvider(_quiz);
    final climb = container(tester).read(provider).requireValue;
    container(
      tester,
    ).read(provider.notifier).answer(climb.question.correctIndex);
    await tester.pump();
    expect(player.take(), [AppSound.correct]);
    await tester.pump(SummitClimbScreen.feedbackDelay);
    await tester.pump();
    expect(player.take(), [AppSound.climb]);
    // Lets the clouds and the owls' timers go.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Semester Rush: a whole match, hop by hop', (tester) async {
    const setup = RushSetup(quizId: _quiz);
    final player = await _open(
      tester,
      Routes.semesterRush(setup.quizId, setup.toQuery()),
      overrides: [
        semesterRushRandomProvider.overrideWithValue(Random(7)),
        semesterRushPaceProvider.overrideWithValue(const RushPace()),
      ],
    );
    expect(player.loaded.toSet(), SemesterRushSounds.all.toSet());
    final provider = semesterRushControllerProvider(setup);
    RushState state() => container(tester).read(provider).requireValue;
    var hops = 0;
    var walks = 0;
    var serial = 0;
    for (var i = 0; i < 4000 && state().phase != RushPhase.finished; i++) {
      final s = state();
      final c = container(tester).read(provider.notifier);
      if (s.walk case final walk? when walk.serial != serial) {
        serial = walk.serial;
        if (!walk.jumps) {
          hops += walk.steps;
          walks++;
        }
      }
      switch (s.phase) {
        case RushPhase.choosing:
          c.choose(RushDifficulty.medium);
        case RushPhase.answering:
          final round = s.ask!.round;
          if (round.isTyped) {
            c
              ..type(round.answer)
              ..submit();
          } else {
            c.answer(round.correctIndex);
          }
        case RushPhase.picking:
          c.pickPlayer(s.match.rivalsOf(RushState.you).first.id);
        case RushPhase.shopping:
          c.leaveCanteen();
        case RushPhase.revealed || RushPhase.event || RushPhase.summary:
          c.next();
        case _:
          break;
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 3));
    expect(state().phase, RushPhase.finished);
    expect(walks, greaterThan(10));
    expect(player.played.where((s) => s == AppSound.hop), hasLength(hops));
    expect(
      player.played,
      containsAll([AppSound.yourTurn, AppSound.dice, AppSound.correct]),
    );
    expect(player.played.last, anyOf(AppSound.victory, AppSound.defeat));
  });

  testWidgets('a quiz', (tester) async {
    final player = RecordingSoundPlayer();
    await openQuestion(
      tester,
      questions: const [designQuestion],
      overrides: [soundPlayerProvider.overrideWithValue(player)],
    );
    expect(player.loaded.toSet(), QuizRunSounds.all.toSet());
    await answer(tester, rightOption);
    expect(player.take(), [AppSound.tap, AppSound.correct]);
  });
}
