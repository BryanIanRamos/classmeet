import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// A Semester Rush match as the user plays it against computer classmates
/// (D-34): turns, studying along, the spaces that ask the user, the
/// Canteen, and the rewards at the end.

const _setup = RushSetup(quizId: sampleQuizId);
const _you = RushState.you;

Future<ProviderContainer> _open({
  RushSetup setup = _setup,
  int seed = 7,
  FakeConfig config = FakeConfig.instant,
  RushPace pace = RushPace.off,
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      semesterRushRandomProvider.overrideWithValue(Random(seed)),
      semesterRushPaceProvider.overrideWithValue(pace),
      ...overrides,
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  final provider = semesterRushControllerProvider(setup);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  await pumpEventQueue();
  return container;
}

RushState _state(ProviderContainer c, [RushSetup setup = _setup]) =>
    c.read(semesterRushControllerProvider(setup)).requireValue;

SemesterRushController _ctl(ProviderContainer c, [RushSetup s = _setup]) =>
    c.read(semesterRushControllerProvider(s).notifier);

/// Answers the question on screen right or wrong.
void _answer(ProviderContainer c, {required bool right}) {
  final round = _state(c).ask!.round;
  if (round.isTyped) {
    _ctl(c).type(right ? round.answer : '${round.answer} nope');
    _ctl(c).submit();
  } else if (right) {
    _ctl(c).answer(round.correctIndex);
  } else {
    _ctl(c).answer(
      [
        for (var i = 0; i < round.options.length; i++)
          if (i != round.correctIndex && !round.removed.contains(i)) i,
      ].first,
    );
  }
}

/// Does what the phase asks: Medium on the user's turn, the first rival,
/// leaves the Canteen, answers [right].
Future<void> _step(ProviderContainer c, {bool right = true}) async {
  final s = _state(c);
  switch (s.phase) {
    case RushPhase.choosing:
      _ctl(c).choose(RushDifficulty.medium);
    case RushPhase.answering:
      _answer(c, right: right);
    case RushPhase.revealed || RushPhase.event || RushPhase.summary:
      _ctl(c).next();
    case RushPhase.picking:
      _ctl(c).pickPlayer(s.match.rivalsOf(_you).first.id);
    case RushPhase.shopping:
      _ctl(c).leaveCanteen();
    case RushPhase.starting || RushPhase.moving:
      // The board holds a moment ([_quick]); then the match goes on.
      await Future<void>.delayed(const Duration(milliseconds: 2));
    case RushPhase.waiting || RushPhase.finished || RushPhase.unplayable:
      return;
  }
  await pumpEventQueue();
}

/// Plays until [stop] holds or the match is over; true when [stop] held.
Future<bool> _playUntil(
  ProviderContainer c,
  bool Function(RushState s) stop, {
  bool right = true,
}) async {
  for (var i = 0; i < 6000; i++) {
    final s = _state(c);
    if (stop(s)) return true;
    if (s.phase == RushPhase.finished) return false;
    await _step(c, right: right);
  }
  fail('The match did not end');
}

/// A container whose match reaches [stop], trying seeds in turn.
Future<ProviderContainer> _reach(
  bool Function(RushState s) stop, {
  RushSetup setup = _setup,
}) async {
  for (var seed = 1; seed <= 30; seed++) {
    final c = await _open(seed: seed, setup: setup);
    if (await _playUntil(c, stop)) return c;
  }
  fail('No seed reached the state');
}

/// A pace fast enough to play through a whole match, slow enough to see.
const _quick = RushPace(
  hop: Duration(milliseconds: 1),
  longestWalk: Duration(milliseconds: 6),
  jump: Duration(milliseconds: 1),
  land: Duration(milliseconds: 1),
  turnIntro: Duration(milliseconds: 1),
);

class _BrokenWallet extends FakeWalletRepository {
  _BrokenWallet() : super(FakeConfig.instant);

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) async => throw const RepositoryException('earn failed');
}

void main() {
  group('setup', () {
    test(
      'the user and three Sophomores, each with the starting Merits',
      () async {
        final c = await _open();
        final s = _state(c);
        expect(s.match.players, hasLength(4));
        expect(s.match.player(_you).name, 'You');
        expect(
          {for (final p in s.match.rivalsOf(_you)) p.name},
          {'Mika', 'Jun', 'Bea'},
        );
        expect(
          s.match.rivalsOf(_you).every((p) => p.level == RushLevel.sophomore),
          isTrue,
        );
        expect(s.match.length, RushLength.quick);
        expect(s.difficulties, RushDifficulty.values.toSet());
      },
    );

    test('a quiz with too few questions cannot be played', () async {
      const small = RushSetup(quizId: 'ite13-quiz-4');
      final c = await _open(setup: small);
      expect(_state(c, small).phase, RushPhase.unplayable);
    });

    test('a setup goes through a route query and back', () {
      const setup = RushSetup(
        quizId: 'q',
        length: RushLength.full,
        classmates: [RushLevel.senior, RushLevel.freshman],
      );
      expect(RushSetup.fromQuery('q', setup.toQuery()), setup);
      expect(setup.toQuery(), {
        'length': 'full',
        'classmates': 'senior,freshman',
      });
      expect(RushSetup.fromQuery('q', const {}), const RushSetup(quizId: 'q'));
      expect(
        RushSetup.fromQuery('q', const {
          'classmates': 'senior,senior,senior,senior,senior,senior,bogus',
        }).classmates,
        hasLength(5),
      );
    });
  });

  group('your turn', () {
    Future<ProviderContainer> yourTurn() =>
        _reach((s) => s.phase == RushPhase.choosing);

    test('choose a difficulty, roll, then answer its question', () async {
      final c = await yourTurn();
      _ctl(c).choose(RushDifficulty.hard);
      await pumpEventQueue();
      final s = _state(c);
      expect(s.phase, RushPhase.answering);
      expect(s.ask!.kind, RushAskKind.turn);
      expect(s.ask!.round.mode, QuestionType.identification);
      expect(s.rolls, hasLength(1));
      expect(s.rolls.single, inInclusiveRange(1, 8));
      expect(s.secondsLeft, RushDifficulty.hard.seconds);
    });

    test('right: Merits, everyone studies along, then the move', () async {
      final c = await yourTurn();
      final before = _state(c);
      final start = before.me.position;
      _ctl(c).choose(RushDifficulty.medium);
      await pumpEventQueue();
      _answer(c, right: true);
      await pumpEventQueue();
      final s = _state(c);
      expect(s.phase, RushPhase.revealed);
      expect(s.right, isTrue);
      expect(s.others.keys.toSet(), {
        for (final p in s.match.rivalsOf(_you)) p.id,
      });
      expect(s.me.merits, before.me.merits + 2);
      expect(s.me.rights, before.me.rights + 1);
      _ctl(c).next();
      await pumpEventQueue();
      final moved = _state(c).match.log.lastWhere(
        (n) => n.kind == RushNoteKind.moved && n.playerId == _you,
      );
      expect(moved.amount, s.rollTotal);
      expect(moved.right, isTrue);
      expect(moved.at, (start + s.rollTotal) % 24);
    });

    test('wrong: one step, and the question goes to the review', () async {
      final c = await yourTurn();
      _ctl(c).choose(RushDifficulty.easy);
      await pumpEventQueue();
      final asked = _state(c).ask!.round;
      _answer(c, right: false);
      await pumpEventQueue();
      expect(_state(c).right, isFalse);
      final miss = _state(c).missed.last;
      expect(miss.round, same(asked));
      expect(
        miss.given,
        asked.isTyped
            ? '${asked.answer} nope'
            : asked.options[_state(c).picked!],
      );
      expect(miss.given, isNot(asked.correctText));
      _ctl(c).next();
      await pumpEventQueue();
      final moved = _state(c).match.log.lastWhere(
        (n) => n.kind == RushNoteKind.moved && n.playerId == _you,
      );
      expect(moved.amount, 1);
    });

    test('the timer runs out: a miss', () async {
      final c = await yourTurn();
      _ctl(c).choose(RushDifficulty.easy);
      await pumpEventQueue();
      for (var i = 0; i < RushDifficulty.easy.seconds; i++) {
        _ctl(c).tick();
      }
      await pumpEventQueue();
      final s = _state(c);
      expect(s.phase, RushPhase.revealed);
      expect((s.right, s.timedOut, s.secondsLeft), (false, true, 0));
    });

    test('calls out of their phase are ignored', () async {
      final c = await yourTurn();
      _ctl(c).next();
      _ctl(c).answer(0);
      _ctl(c).leaveCanteen();
      _ctl(c).pickPlayer('classmate-0');
      await pumpEventQueue();
      expect(_state(c).phase, RushPhase.choosing);
      _ctl(c).choose(RushDifficulty.medium);
      await pumpEventQueue();
      _ctl(c).choose(RushDifficulty.easy);
      await pumpEventQueue();
      expect(_state(c).ask!.difficulty, RushDifficulty.medium);
    });
  });

  group("a classmate's turn", () {
    test('the user studies along on their question', () async {
      final c = await _reach(
        (s) =>
            s.phase == RushPhase.answering && s.ask!.kind == RushAskKind.along,
      );
      final s = _state(c);
      expect(s.ask!.otherId, s.match.active.id);
      expect(s.isYourTurn, isFalse);
      final merits = s.me.merits;
      _answer(c, right: true);
      await pumpEventQueue();
      expect(_state(c).me.merits, merits + RushRules.studyAlongMerits);
      expect(_state(c).others, contains(s.match.active.id));
    });

    test('the turn ends with a summary of what it did', () async {
      final c = await _reach(
        (s) => s.phase == RushPhase.summary && !s.isYourTurn,
      );
      final notes = _state(c).turnNotes;
      expect(notes.where((n) => n.kind == RushNoteKind.moved), isNotEmpty);
    });
  });

  group('spaces', () {
    test('a Duel: pick a rival, then three questions against them', () async {
      final c = await _reach(
        (s) => s.phase == RushPhase.picking && s.pick == RushPick.duel,
      );
      final rival = _state(c).match.rivalsOf(_you).last.id;
      _ctl(c).pickPlayer(rival);
      await pumpEventQueue();
      for (var i = 1; i <= 3; i++) {
        final s = _state(c);
        expect(s.ask!.kind, RushAskKind.duel);
        expect((s.ask!.index, s.ask!.count, s.ask!.otherId), (i, 3, rival));
        expect(s.others.keys, [rival]);
        _answer(c, right: true);
        await pumpEventQueue();
        _ctl(c).next();
        await pumpEventQueue();
      }
      final result = _state(c).match.log.lastWhere(
        (n) =>
            n.kind == RushNoteKind.duelWon || n.kind == RushNoteKind.duelDraw,
      );
      expect({result.playerId, result.otherId}, {_you, rival});
    });

    test('the Canteen: buy, then leave', () async {
      final c = await _reach(
        (s) => s.phase == RushPhase.shopping && s.me.merits >= 4,
      );
      final merits = _state(c).me.merits;
      final items = _state(c).me.items.length;
      _ctl(c).buy(RushItem.notes);
      await pumpEventQueue();
      if (items < RushRules.itemSlots) {
        expect(_state(c).me.items, hasLength(items + 1));
        expect(_state(c).me.merits, merits - 4);
      }
      _ctl(c).leaveCanteen();
      await pumpEventQueue();
      expect(_state(c).phase, RushPhase.summary);
    });

    test('every kind of question and stop comes up', () async {
      final phases = <RushPhase>{};
      final kinds = <RushAskKind>{};
      for (var seed = 1; seed <= 4; seed++) {
        final setup = RushSetup(
          quizId: sampleQuizId,
          length: RushLength.full,
          classmates: [for (var i = 0; i < 5; i++) RushLevel.senior],
        );
        final c = await _open(seed: seed, setup: setup);
        for (var i = 0; i < 4000; i++) {
          final s = _state(c, setup);
          phases.add(s.phase);
          if (s.ask case final ask?) kinds.add(ask.kind);
          if (s.phase == RushPhase.finished) break;
          final ctl = _ctl(c, setup);
          switch (s.phase) {
            case RushPhase.choosing:
              ctl.choose(RushDifficulty.hard);
            case RushPhase.answering:
              final round = s.ask!.round;
              if (round.isTyped) {
                ctl.type(round.answer);
                ctl.submit();
              } else {
                ctl.answer(round.correctIndex);
              }
            case RushPhase.revealed || RushPhase.event || RushPhase.summary:
              ctl.next();
            case RushPhase.picking:
              ctl.pickPlayer(s.match.rivalsOf(_you).first.id);
            case RushPhase.shopping:
              ctl.leaveCanteen();
            case RushPhase.waiting ||
                RushPhase.starting ||
                RushPhase.moving ||
                RushPhase.finished ||
                RushPhase.unplayable:
              break;
          }
          await pumpEventQueue();
        }
      }
      expect(
        phases,
        // Practice never waits for people (online only, D-36).
        containsAll(
          RushPhase.values.toSet()
            ..remove(RushPhase.unplayable)
            ..remove(RushPhase.waiting)
            // The pace is off here: walks and turn starts show at once.
            ..remove(RushPhase.starting)
            ..remove(RushPhase.moving),
        ),
      );
      expect(
        kinds,
        containsAll({
          RushAskKind.turn,
          RushAskKind.along,
          RushAskKind.examHall,
          RushAskKind.duel,
          RushAskKind.popQuiz,
          RushAskKind.groupStudy,
        }),
      );
    });
  });

  group('the end', () {
    test('a quick match ends after 8 rounds with standings', () async {
      final c = await _open();
      expect(await _playUntil(c, (_) => false), isFalse);
      final s = _state(c);
      expect(s.phase, RushPhase.finished);
      expect(s.match.finished, isTrue);
      expect(s.match.round, 8);
      expect(s.me.answered, greaterThan(8));
    });

    test('XP and study points are added once', () async {
      final c = await _open();
      final before = await c.read(walletRepositoryProvider).fetchWallet();
      await _playUntil(c, (_) => false);
      await pumpEventQueue();
      final s = _state(c);
      expect(s.xp, greaterThan(RushRules.xpForFinishing));
      expect(s.studyPoints, s.xp ~/ 10);
      final after = await c.read(walletRepositoryProvider).fetchWallet();
      expect(after.studyPoints, before.studyPoints + s.studyPoints);
      expect(after.talons, before.talons);
      expect(s.rewardFailed, isFalse);
    });

    test('a failed save says so', () async {
      final c = await _open(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_BrokenWallet()),
        ],
      );
      await _playUntil(c, (_) => false);
      await pumpEventQueue();
      expect(_state(c).rewardFailed, isTrue);
      expect(_state(c).phase, RushPhase.finished);
    });

    test('a restart while loading never pays the last match again', () async {
      const slow = FakeConfig(latency: Duration(milliseconds: 20));
      final c = await _open(config: slow);
      await _playUntil(c, (_) => false);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final paid = await c.read(walletRepositoryProvider).fetchWallet();
      _ctl(c).restart();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await pumpEventQueue();
      final after = await c.read(walletRepositoryProvider).fetchWallet();
      expect(after.studyPoints, paid.studyPoints);
      expect(_state(c).match.round, 1);
      expect(_state(c).phase, isNot(RushPhase.finished));
    });

    test('restart: a new match with the same setup', () async {
      final c = await _open();
      await _playUntil(c, (s) => s.match.round == 2);
      _ctl(c).restart();
      await c.read(semesterRushControllerProvider(_setup).future);
      await pumpEventQueue();
      expect(_state(c).match.round, 1);
      expect(_state(c).match.log, isEmpty);
    });
  });
  group('watching the board', () {
    RushWalk walk(int steps, [RushWalkKind kind = RushWalkKind.right]) =>
        RushWalk(
          serial: 1,
          playerId: _you,
          from: 0,
          path: [for (var i = 1; i <= steps; i++) i],
          kind: kind,
        );

    test('a long walk hops faster, at most the longest walk', () {
      const pace = RushPace();
      expect(pace.moveOf(walk(3)), pace.hop * 3);
      expect(pace.moveOf(walk(20)), pace.longestWalk);
      expect(pace.moveOf(walk(1, RushWalkKind.shortcut)), pace.jump);
      expect(pace.waitOf(walk(3)), pace.hop * 3 + pace.land);
      expect(RushPace.off.waitOf(walk(3)), Duration.zero);
    });

    test('the pace is off with the clock', () {
      final off = ProviderContainer(
        overrides: [semesterRushClockProvider.overrideWithValue(false)],
      );
      addTearDown(off.dispose);
      expect(off.read(semesterRushPaceProvider), same(RushPace.off));
      final on = ProviderContainer();
      addTearDown(on.dispose);
      expect(on.read(semesterRushPaceProvider).hop, greaterThan(Duration.zero));
    });

    test(
      'every move walks its path, and others\' turns start on the board',
      () async {
        final c = await _open(pace: _quick);
        final walks = <RushState>[];
        final starts = <RushState>[];
        RushPhase? last;
        c.listen(semesterRushControllerProvider(_setup), (_, next) {
          final s = next.value;
          if (s == null) return;
          if (s.phase == RushPhase.moving &&
              (walks.isEmpty || walks.last.walk!.serial != s.walk!.serial)) {
            walks.add(s);
          }
          if (s.phase == RushPhase.starting && last != RushPhase.starting) {
            starts.add(s);
          }
          last = s.phase;
        });
        expect(await _playUntil(c, (_) => false), isFalse);

        expect(starts, isNotEmpty);
        for (final s in starts) {
          expect(s.isYourTurn, isFalse);
          expect(s.ask, isNull);
          expect(s.difficulty, isNotNull);
          expect(s.rolls, isNotEmpty);
        }

        expect(walks, isNotEmpty);
        final kinds = <RushWalkKind>{};
        for (final s in walks) {
          final w = s.walk!;
          kinds.add(w.kind);
          expect(w.playerId, s.match.active.id);
          // The match already has the token on its stop.
          expect(s.match.player(w.playerId).position, w.to);
          if (w.jumps) {
            expect(w.steps, 1);
            expect(RushBoard.spaceAt(w.to), RushSpace.examHall);
            continue;
          }
          expect(w.path, RushBoard.path(w.from, w.steps));
          final note = s.match.log.last;
          expect(note.kind, RushNoteKind.moved);
          expect(note.amount, w.steps);
          expect(note.at, w.to);
          if (w.kind == RushWalkKind.missed) expect(w.steps, 1);
        }
        expect(kinds, containsAll({RushWalkKind.right, RushWalkKind.missed}));
        // Each walk is a new one, so the board starts it afresh.
        final serials = [for (final s in walks) s.walk!.serial];
        expect(serials.toSet().length, serials.length);
      },
    );

    test('with the pace off nothing holds', () async {
      final c = await _open();
      final phases = <RushPhase>{};
      c.listen(
        semesterRushControllerProvider(_setup),
        (_, next) => phases.add(next.value!.phase),
      );
      await _playUntil(c, (s) => s.match.round == 3);
      expect(phases, isNot(contains(RushPhase.starting)));
      expect(phases, isNot(contains(RushPhase.moving)));
    });
  });
}
