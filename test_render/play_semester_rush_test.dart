import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

const _setup = RushSetup(quizId: 'intro-computing');

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SemesterRushScreen)));

SemesterRushController _ctl(WidgetTester tester) =>
    _container(tester).read(semesterRushControllerProvider(_setup).notifier);

RushState _state(WidgetTester tester) => _container(
  tester,
).read(semesterRushControllerProvider(_setup)).requireValue;

/// Plays right answers at Medium (the first rival, out of the Canteen)
/// until [stop] holds; a match that ends first starts again.
Future<void> _until(
  WidgetTester tester,
  bool Function(RushState s) stop,
) async {
  for (var i = 0; i < 20000; i++) {
    // A restarted match shows the old one while it loads.
    if (_container(
      tester,
    ).read(semesterRushControllerProvider(_setup)).isLoading) {
      await tester.pump();
      continue;
    }
    final s = _state(tester);
    if (stop(s)) return;
    final c = _ctl(tester);
    switch (s.phase) {
      case RushPhase.choosing:
        c.choose(RushDifficulty.medium);
      case RushPhase.answering:
        final round = s.ask!.round;
        if (round.isTyped) {
          c.type(round.answer);
          c.submit();
        } else {
          c.answer(round.correctIndex);
        }
      case RushPhase.revealed || RushPhase.event || RushPhase.summary:
        c.next();
      case RushPhase.picking:
        c.pickPlayer(s.match.rivalsOf(RushState.you).first.id);
      case RushPhase.shopping:
        c.leaveCanteen();
      case RushPhase.waiting:
        c.tick();
      case RushPhase.starting || RushPhase.moving:
        // The board holds a moment (the paced renders); then it goes on.
        await tester.pump(const Duration(milliseconds: 100));
      case RushPhase.finished:
        c.restart();
      case RushPhase.unplayable:
        fail('The quiz cannot be played');
    }
    await tester.pump();
  }
  fail('The state never came');
}

/// Semester Rush (D-34, no Figma frame): the states to look at by eye.
void main() {
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    // A new die per pump, so both sizes play the same match.
    semesterRushRandomProvider.overrideWith((_) => Random(3)),
    semesterRushClockProvider.overrideWithValue(false),
  ];
  const screen = SemesterRushScreen(setup: _setup);

  Future<void> render(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester tester) prepare, {
    bool fullPage = false,
    bool paced = false,
  }) => renderScreen(
    tester,
    'semester-rush/$name',
    screen,
    overrides: [
      ...overrides,
      if (paced) semesterRushPaceProvider.overrideWithValue(const RushPace()),
    ],
    fullPage: fullPage,
    // A walk is caught mid-hop, not settled.
    settle: !paced,
    prepare: (tester) async {
      await tester.pump();
      await prepare(tester);
    },
  );

  testWidgets('semester rush: your turn', (tester) async {
    await render(
      tester,
      '01_your_turn',
      (t) => _until(t, (s) => s.phase == RushPhase.choosing),
      fullPage: true,
    );
  });

  testWidgets('semester rush: your question', (tester) async {
    await render(tester, '02_question', (t) async {
      await _until(t, (s) => s.phase == RushPhase.choosing);
      _ctl(t).choose(RushDifficulty.medium);
      await t.pump();
    });
  });

  testWidgets('semester rush: the answer and everyone else', (tester) async {
    await render(tester, '03_revealed', (t) async {
      await _until(t, (s) => s.phase == RushPhase.choosing);
      _ctl(t).choose(RushDifficulty.medium);
      await t.pump();
      _ctl(t).answer(_state(t).ask!.round.correctIndex);
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('semester rush: a wrong typed answer', (tester) async {
    await render(tester, '04b_typed_wrong', (t) async {
      await _until(t, (s) => s.phase == RushPhase.choosing);
      _ctl(t).choose(RushDifficulty.hard);
      await t.pump();
      _ctl(t)
        ..type('Central unit')
        ..submit();
      await t.pump();
    }, fullPage: true);
  });

  testWidgets('semester rush: a hard question, typed', (tester) async {
    await render(tester, '04_typed', (t) async {
      await _until(t, (s) => s.phase == RushPhase.choosing);
      _ctl(t).choose(RushDifficulty.hard);
      await t.pump();
    });
  });

  testWidgets("semester rush: a classmate's turn, answering along", (
    tester,
  ) async {
    await render(
      tester,
      '05_along',
      (t) => _until(
        t,
        (s) =>
            s.phase == RushPhase.answering && s.ask!.kind == RushAskKind.along,
      ),
    );
  });

  testWidgets("semester rush: a turn's summary", (tester) async {
    await render(
      tester,
      '06_summary',
      (t) => _until(
        t,
        (s) =>
            s.phase == RushPhase.summary &&
            s.turnNotes.length >= 3 &&
            s.match.round >= 3,
      ),
      fullPage: true,
    );
  });

  testWidgets('semester rush: the Canteen', (tester) async {
    await render(
      tester,
      '07_canteen',
      (t) => _until(t, (s) => s.phase == RushPhase.shopping),
      fullPage: true,
    );
  });

  testWidgets('semester rush: a Duel, picking a rival', (tester) async {
    await render(
      tester,
      '08_pick_duel',
      (t) => _until(
        t,
        (s) => s.phase == RushPhase.picking && s.pick == RushPick.duel,
      ),
      fullPage: true,
    );
  });

  testWidgets('semester rush: a Duel question', (tester) async {
    await render(
      tester,
      '09_duel',
      (t) => _until(
        t,
        (s) =>
            s.phase == RushPhase.answering && s.ask!.kind == RushAskKind.duel,
      ),
    );
  });

  testWidgets("semester rush: Ollie's Event", (tester) async {
    await render(
      tester,
      '10_event',
      (t) => _until(t, (s) => s.phase == RushPhase.event),
      fullPage: true,
    );
  });

  testWidgets('semester rush: Finals week', (tester) async {
    await render(
      tester,
      '11_finals',
      (t) =>
          _until(t, (s) => s.phase == RushPhase.choosing && s.match.isFinals),
      fullPage: true,
    );
  });

  testWidgets('semester rush: the results', (tester) async {
    await render(
      tester,
      '12_results',
      (t) => _until(t, (s) => s.phase == RushPhase.finished),
      fullPage: true,
    );
  });
  testWidgets('semester rush: a token walking the board', (tester) async {
    await render(
      tester,
      '21_walking',
      (t) =>
          _until(t, (s) => s.phase == RushPhase.moving && s.walk!.steps >= 5),
      paced: true,
    );
  });

  testWidgets("semester rush: a classmate's turn starting", (tester) async {
    await render(
      tester,
      '22_turn_start',
      (t) => _until(t, (s) => s.phase == RushPhase.starting),
      paced: true,
    );
  });
}
