import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/application/quiz_battle_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_battle_screen.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Waits held until the render releases them.
class _Waits {
  bool hold = false;
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    if (!hold) return Future.value();
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  Future<void> release(WidgetTester tester) async {
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final done in now) {
        done.complete();
      }
      await tester.pump();
    }
  }
}

final _waits = _Waits();
const _seed = 3;

FakeRushRoomRepository _repo() => FakeRushRoomRepository(
  FakeConfig.instant,
  wait: _waits.call,
  random: Random(_seed),
);

Future<RushRoom> _open(FakeRushRoomRepository rooms) => rooms.createRoom(
  quizId: sampleQuizId,
  quizTitle: 'Intro to Computing Quiz',
  length: RushLength.quick,
  game: RoomGame.quizBattle,
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(QuizBattleScreen)));

/// A Quiz Battle (D-37, INC-110, no Figma frame), to look at by eye.
void main() {
  late String code;

  setUpAll(() async {
    code = (await _open(_repo())).code;
  });

  QuizBattleState state(WidgetTester t) =>
      _container(t).read(quizBattleControllerProvider(code)).requireValue;
  QuizBattleController ctl(WidgetTester t) =>
      _container(t).read(quizBattleControllerProvider(code).notifier);

  /// Seats Ara, starts the room, and opens the battle.
  Future<void> seat(WidgetTester t) async {
    _waits
      ..hold = false
      ..pending.clear();
    final rooms =
        _container(t).read(rushRoomRepositoryProvider)
            as FakeRushRoomRepository;
    final room = await _open(rooms);
    expect(room.code, code);
    await rooms.invite(code, 'ara-dela-cruz');
    await t.pump();
    await rooms.start(code);
    _waits.hold = true;
    _container(t).invalidate(quizBattleControllerProvider(code));
    await t.pump();
    await t.pump();
  }

  /// Answers the round right (or not), typed or picked.
  void answer(WidgetTester t, {required bool right}) {
    final round = state(t).round!;
    if (round.isTyped) {
      ctl(t)
        ..type(right ? round.answer : 'not it')
        ..submit();
    } else {
      ctl(
        t,
      ).answer(right ? round.correctIndex : (round.correctIndex == 0 ? 1 : 0));
    }
  }

  /// At a stop: Ready, Ara's cards, and on.
  Future<void> pass(WidgetTester t) async {
    if (!state(t).atStop || state(t).finished) return;
    ctl(t).ready();
    await _waits.release(t);
    await ctl(t).next();
    await t.pump();
  }

  /// [rounds] rounds answered right, each revealed and moved on from,
  /// through the stops on the way.
  Future<void> play(WidgetTester t, int rounds) async {
    for (var i = 0; i < rounds && !state(t).finished; i++) {
      await pass(t);
      answer(t, right: true);
      await _waits.release(t);
      await ctl(t).next();
      await t.pump();
    }
    await pass(t);
  }

  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    streakRunClockProvider.overrideWithValue(false),
    quizBattleRandomProvider.overrideWith((_) => Random(_seed)),
    rushRoomRepositoryProvider.overrideWith((_) => _repo()),
    playIntrosProvider.overrideWithValue(false),
  ];

  Future<void> render(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester t) prepare, {
    bool fullPage = false,
  }) => renderScreen(
    tester,
    'quiz-battle/$name',
    QuizBattleScreen(code: code),
    overrides: overrides,
    fullPage: fullPage,
    prepare: (t) async {
      await t.pump();
      await seat(t);
      await prepare(t);
    },
  );

  testWidgets('quiz battle: a round', (tester) async {
    await render(tester, '01_round', (t) async {
      await play(t, 2);
      for (var i = 0; i < 7; i++) {
        ctl(t).tick();
      }
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('quiz battle: waiting for the friend', (tester) async {
    await render(tester, '02_waiting', (t) async {
      await play(t, 1);
      answer(t, right: true);
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('quiz battle: the round revealed', (tester) async {
    await render(tester, '03_revealed', (t) async {
      await play(t, 1);
      answer(t, right: false);
      await _waits.release(t);
    }, fullPage: true);
  });

  testWidgets('quiz battle: the results', (tester) async {
    await render(tester, '04_results', (t) async {
      for (var i = 0; i < 40 && !state(t).finished; i++) {
        await pass(t);
        if (state(t).finished) break;
        answer(t, right: i.isEven);
        await _waits.release(t);
        await ctl(t).next();
        await t.pump();
      }
    }, fullPage: true);
  });

  testWidgets('quiz battle: the free card stop', (tester) async {
    await render(tester, '06_free_stop', (t) async {
      ctl(t)
        ..buy(0)
        ..choose(BattleCard.shield);
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('quiz battle: a card stop with points', (tester) async {
    await render(tester, '07_stop', (t) async {
      ctl(t).buy(2);
      await pass(t);
      // Three rounds to the second stop.
      for (var i = 0; i < 3; i++) {
        answer(t, right: true);
        await _waits.release(t);
        await ctl(t).next();
        await t.pump();
      }
      final stop = state(t).stop!;
      for (var i = 0; i < stop.offers.length; i++) {
        if (ctl(t).canBuy(i)) {
          ctl(t).buy(i);
          break;
        }
      }
      final card = state(t).me.hand.last;
      ctl(t).choose(card);
      for (var i = 0; i < 4; i++) {
        ctl(t).tick();
      }
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('quiz battle: both cards revealed', (tester) async {
    await render(tester, '08_stop_revealed', (t) async {
      ctl(t)
        ..buy(1)
        ..choose(BattleCard.freeze)
        ..ready();
      await _waits.release(t);
    }, fullPage: true);
  });

  testWidgets('quiz battle room: the host', (tester) async {
    final rooms = _repo();
    _waits.hold = false;
    final room = await _open(rooms);
    await rooms.invite(room.code, 'ara-dela-cruz');
    await tester.pump();
    await renderScreen(
      tester,
      'quiz-battle/05_room',
      RushRoomScreen(code: room.code),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
    );
  });
}
