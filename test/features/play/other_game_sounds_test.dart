import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/quiz_repository.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/game_sounds.dart';
import 'package:classmeet/features/play/application/quiz_battle_controller.dart';
import 'package:classmeet/features/play/application/quiz_run_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/application/streak_race_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_actors.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_battle_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_run_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/semester_rush_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/streak_sounds.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_climb_sounds.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Which sounds each game gives, and when (Boss Fight has its own test).

/// The cues as (sound, milliseconds).
List<(AppSound, int)> _heard(List<GameSoundCue> cues) => [
  for (final cue in cues) (cue.sound, cue.at.inMilliseconds),
];

void main() {
  late List<Question> questions;
  late BossFightRound tapped;
  late BossFightRound typed;

  setUpAll(() async {
    final container = ProviderContainer();
    final QuizRepository quizzes = container.read(quizRepositoryProvider);
    questions = await quizzes.fetchQuestions('intro-computing');
    container.dispose();
    BossFightRound round(QuestionType type, List<String> options) =>
        BossFightRound(
          question: questions.first,
          mode: type,
          options: options,
          answer: 'A',
        );
    tapped = round(QuestionType.multipleChoice, const ['A', 'B', 'C']);
    typed = round(QuestionType.identification, const []);
  });

  test('every sound belongs to a game, and is loaded by it', () {
    expect({
      ...BossFightSounds.all,
      ...QuizBattleSounds.all,
      ...StreakSounds.all,
      ...SummitClimbSounds.all,
      ...SemesterRushSounds.all,
      ...QuizRunSounds.all,
    }, AppSound.values.toSet());
  });

  test('a clock ticks aloud for its last five seconds', () {
    expect(tickCue(7, 6), isEmpty);
    expect(_heard(tickCue(6, 5)), [(AppSound.tick, 0)]);
    expect(_heard(tickCue(2, 1)), [(AppSound.tick, 0)]);
    expect(tickCue(1, 0), isEmpty, reason: 'time is up instead');
    expect(tickCue(3, 15), isEmpty, reason: 'a new question');
    expect(tickCue(null, 5), isEmpty);
  });

  group('Streak Run', () {
    late StreakRunState run;
    setUp(() => run = StreakRunState(questions: questions, previousBest: 100));
    List<(AppSound, int)> cues(StreakRunState a, StreakRunState b) =>
        _heard(StreakSounds.runCues(a, b));

    test('right answers climb with the combo, up to its cap', () {
      final sounds = [
        for (var combo = 0; combo < 7; combo++)
          cues(
            run.copyWith(combo: combo),
            run.copyWith(combo: combo + 1, picked: 0),
          ).single.$1,
      ];
      expect(sounds, [
        AppSound.correct,
        AppSound.streak2,
        AppSound.streak3,
        AppSound.streak4,
        AppSound.streak5,
        AppSound.streak5,
        AppSound.streak5,
      ]);
    });

    test('a miss: plain, ending a combo, or out of time', () {
      final missed = run.copyWith(picked: 1, combo: 0);
      expect(cues(run, missed), [(AppSound.wrong, 0)]);
      expect(cues(run.copyWith(combo: 3), missed), [(AppSound.streakLost, 0)]);
      expect(
        cues(
          run.copyWith(combo: 3),
          run.copyWith(combo: 0, secondsLeft: 0, timedOut: true),
        ),
        [(AppSound.timeUp, 0)],
      );
    });

    test('a power-up, and the end', () {
      expect(cues(run, run.copyWith(used: {StreakPower.moreTime})), [
        (AppSound.powerUp, 0),
      ]);
      final done = run.copyWith(finished: true);
      expect(cues(run, done), [(AppSound.victory, 0)]);
      expect(cues(run, done.copyWith(lives: 0)), [(AppSound.defeat, 0)]);
      expect(cues(run, done.copyWith(lives: 0, score: 101)), [
        (AppSound.victory, 0),
      ], reason: 'a new best');
      expect(cues(done, done.copyWith(best: 100)), isEmpty);
    });

    test('a race: your own answers only, then your place', () {
      const me = StreakRacer(id: 'me', name: 'You', isMe: true, combo: 1);
      const ara = StreakRacer(id: 'ara', name: 'Ara');
      final race = StreakRaceState(
        questions: questions,
        racers: const [me, ara],
        previousBest: 0,
        marks: const {'me': RaceMark.pending, 'ara': RaceMark.pending},
        secondsLeft: 5,
      );
      List<(AppSound, int)> heard(StreakRaceState a, StreakRaceState b) =>
          _heard(StreakSounds.raceCues(a, b));
      final araIn = race.copyWith(
        marks: const {'me': RaceMark.pending, 'ara': RaceMark.right},
      );
      expect(heard(race, araIn), isEmpty);
      final mineIn = race.copyWith(
        racers: [me.after(RaceMark.right), ara],
        marks: const {'me': RaceMark.right, 'ara': RaceMark.pending},
      );
      expect(heard(race, mineIn), [(AppSound.streak2, 0)]);
      expect(heard(race, race.copyWith(secondsLeft: 4)), [(AppSound.tick, 0)]);
      expect(heard(mineIn, mineIn.copyWith(secondsLeft: 4)), isEmpty);
      expect(heard(mineIn, mineIn.copyWith(finished: true)), [
        (AppSound.victory, 0),
      ]);
      expect(
        heard(
          race,
          race.copyWith(
            racers: [me, ara.after(RaceMark.right)],
            finished: true,
          ),
        ),
        [(AppSound.defeat, 0)],
      );
    });
  });

  group('Summit Climb', () {
    late SummitClimbState climb;
    setUp(() => climb = SummitClimbState(deck: questions, drawn: 1, step: 1));
    List<(AppSound, int)> cues(SummitClimbState a, SummitClimbState b) =>
        _heard(SummitClimbSounds.cuesOf(a, b));
    final later = SummitClimbSounds.afterClimb.inMilliseconds;
    final fall = SummitClimbSounds.afterFall.inMilliseconds;

    test('answers', () {
      final right = questions.first.correctIndex;
      expect(cues(climb, climb.copyWith(picked: right)), [
        (AppSound.correct, 0),
      ]);
      expect(cues(climb, climb.copyWith(picked: right == 0 ? 1 : 0)), [
        (AppSound.wrong, 0),
      ]);
      expect(cues(climb, climb.copyWith(timedOut: true, secondsLeft: 0)), [
        (AppSound.timeUp, 0),
      ]);
    });

    test('climbing, slips and the rope', () {
      SummitClimbState next(SummitNews news, {int step = 1}) =>
          climb.copyWith(drawn: 2, step: step, news: news);
      expect(cues(climb, next(SummitNews.climbed, step: 2)), [
        (AppSound.climb, 0),
      ]);
      expect(cues(climb, next(SummitNews.mateSlipped, step: 2)), [
        (AppSound.climb, 0),
        (AppSound.slip, later),
      ]);
      expect(cues(climb, next(SummitNews.youSlipped)), [(AppSound.slip, 0)]);
      expect(cues(climb, next(SummitNews.pulledUp)), [(AppSound.pullUp, 0)]);
      expect(cues(climb, next(SummitNews.ropeFrayed)), [
        (AppSound.ropeFray, 0),
      ]);
    });

    test('camp, gear and leaving it', () {
      final camp = climb.copyWith(
        step: 3,
        phase: SummitPhase.camp,
        news: SummitNews.campReached,
      );
      expect(cues(climb, camp), [(AppSound.climb, 0), (AppSound.heal, later)]);
      final geared = camp.copyWith(gear: () => SummitGear.tent);
      expect(cues(camp, geared), [(AppSound.powerUp, 0)]);
      expect(
        cues(geared, geared.copyWith(phase: SummitPhase.question, drawn: 2)),
        [(AppSound.tap, 0)],
      );
    });

    test('the ends', () {
      expect(cues(climb, climb.copyWith(step: 2, phase: SummitPhase.summit)), [
        (AppSound.climb, 0),
        (AppSound.victory, later),
      ]);
      expect(
        cues(
          climb,
          climb.copyWith(
            phase: SummitPhase.snapped,
            news: SummitNews.ropeFrayed,
          ),
        ),
        [(AppSound.ropeFray, 0), (AppSound.defeat, fall)],
      );
      expect(
        cues(
          climb,
          climb.copyWith(
            drawn: 2,
            phase: SummitPhase.stormed,
            news: SummitNews.none,
          ),
        ),
        [(AppSound.storm, 0), (AppSound.defeat, fall)],
      );
      final done = climb.copyWith(phase: SummitPhase.summit);
      expect(cues(done, done.copyWith(saved: true)), isEmpty);
      expect(
        cues(
          done.copyWith(drawn: 9),
          SummitClimbState(deck: questions, drawn: 1),
        ),
        isEmpty,
        reason: 'climbing again',
      );
    });
  });

  group('Quiz Battle', () {
    QuizBattleState battle(BossFightRound round) => QuizBattleState(
      rivalId: 'ara',
      rivalName: 'Ara Dela Cruz',
      round: round,
    );
    List<(AppSound, int)> cues(
      QuizBattleState a,
      QuizBattleState b, {
      bool animate = true,
    }) => _heard(QuizBattleSounds.cuesOf(a, b, animate: animate));
    final blow = BossFightStrike.hero.blows.single;

    test('a tapped answer is heard at once, not again at the reveal', () {
      final b = battle(tapped);
      final mine = b.copyWith(picked: 0, myRight: true, mySeconds: 3);
      expect(cues(b, mine), [(AppSound.correct, 0)]);
      final shown = mine.copyWith(
        rivalRight: false,
        outcome: BattleOutcome.youHit,
        strikes: 1,
        lastHit: const BattleHit(byMe: true, onMe: false, hearts: 1),
      );
      expect(cues(mine, shown), [(AppSound.hit, blow)]);
    });

    test('a typed answer keeps its secret until the reveal', () {
      final b = battle(typed);
      for (final right in [true, false]) {
        final sent = b.copyWith(typed: 'x', myRight: right, mySeconds: 3);
        expect(cues(b, sent), [(AppSound.tap, 0)], reason: 'right: $right');
        expect(
          cues(
            sent,
            sent.copyWith(rivalRight: right, outcome: BattleOutcome.tie),
          ),
          [(right ? AppSound.correct : AppSound.wrong, 0)],
        );
      }
    });

    test('hits: on you, blocked, a Power strike, no animation', () {
      final b = battle(tapped).copyWith(myRight: true, mySeconds: 3);
      List<(AppSound, int)> hit(BattleHit hit, {bool animate = true}) => cues(
        b,
        b.copyWith(outcome: BattleOutcome.tie, strikes: 1, lastHit: hit),
        animate: animate,
      );
      expect(hit(const BattleHit(byMe: false, onMe: true, hearts: 1)), [
        (AppSound.hurt, blow),
      ]);
      expect(
        hit(
          const BattleHit(byMe: false, onMe: true, hearts: 0, blocked: true),
          animate: false,
        ),
        [(AppSound.guard, 0)],
      );
      final [first, second] = BossFightStrike.heroPower.blows;
      expect(hit(const BattleHit(byMe: true, onMe: false, hearts: 2)), [
        (AppSound.hit, first),
        (AppSound.powerHit, second),
      ]);
    });

    test('out of time, a card stop, a Freeze and the results', () {
      final b = battle(tapped);
      expect(
        cues(
          b,
          b.copyWith(
            secondsLeft: 0,
            myRight: false,
            rivalRight: false,
            outcome: BattleOutcome.bothMissed,
          ),
        ),
        [(AppSound.timeUp, 0)],
      );
      const stop = BattleStop(
        no: 1,
        offers: BattleCardRules.freeCards,
        rivalOffers: BattleCardRules.freeCards,
      );
      final at = b.moveTo(roundNo: 1, round: tapped, stop: stop);
      expect(cues(at, at.copyWith(stop: stop.copyWith(bought: {0}))), [
        (AppSound.coin, 0),
      ]);
      expect(
        cues(
          at,
          at.copyWith(
            stop: stop.shown(mine: BattleCard.heal, theirs: null, hits: []),
          ),
        ),
        [(AppSound.heal, 0)],
      );
      expect(cues(at, b.moveTo(roundNo: 1, round: tapped, frozenMe: true)), [
        (AppSound.enemySpell, 0),
      ]);
      final done = b.copyWith(finished: true);
      expect(cues(b, done), [(AppSound.correct, 0)], reason: 'a draw');
      expect(cues(b, done.copyWith(rivalLeft: true)), [(AppSound.victory, 0)]);
      expect(cues(b, done.copyWith(me: const BattleSide(hearts: 0))), [
        (AppSound.defeat, 0),
      ]);
    });
  });

  group('Semester Rush', () {
    const you = RushPlayer(id: RushState.you, name: 'You');
    const mika = RushPlayer(id: 'mika', name: 'Mika');
    const pace = RushPace();

    RushState rush(RushMatch match, {RushPhase phase = RushPhase.revealed}) =>
        RushState(match: match, difficulties: const {}, phase: phase);
    RushMatch match({Map<int, String> traps = const {}}) => RushMatch(
      players: const [you, mika],
      length: RushLength.quick,
      board: RushBoard(),
      traps: traps,
    );
    List<(AppSound, int)> cues(
      RushState a,
      RushState b, {
      bool animate = true,
    }) => _heard(SemesterRushSounds.cuesOf(a, b, pace: pace, animate: animate));
    RushWalk walk(List<int> path, [RushWalkKind kind = RushWalkKind.right]) =>
        RushWalk(
          serial: 1,
          playerId: RushState.you,
          from: 0,
          path: path,
          kind: kind,
        );

    test('your turn, the dice, answers and cards', () {
      final s = rush(match(), phase: RushPhase.summary);
      expect(cues(s, s.copyWith(phase: RushPhase.choosing)), [
        (AppSound.yourTurn, 0),
      ]);
      expect(cues(s, s.copyWith(rolls: [4])), [(AppSound.dice, 0)]);
      expect(cues(s, s.copyWith(phase: RushPhase.revealed, right: true)), [
        (AppSound.correct, 0),
      ]);
      expect(
        cues(
          s,
          s.copyWith(phase: RushPhase.revealed, right: false, timedOut: true),
        ),
        [(AppSound.timeUp, 0)],
      );
      expect(cues(s, s.copyWith(phase: RushPhase.event)), [
        (AppSound.cardPop, 0),
      ]);
    });

    test('a token hops with the board, and a trap waits for its landing', () {
      final before = rush(match(traps: {3: 'mika'}));
      final moved = before.match
          .move(3)
          .note(const RushNote(RushNoteKind.moved, RushState.you, amount: 3));
      final told = before.copyWith(match: moved);
      expect(cues(before, told), isEmpty, reason: 'the walk comes next');
      final walking = told.copyWith(
        phase: RushPhase.moving,
        walk: walk([1, 2, 3]),
      );
      final hop = pace.hop.inMilliseconds;
      expect(cues(told, walking), [
        (AppSound.hop, hop),
        (AppSound.hop, 2 * hop),
        (AppSound.hop, 3 * hop),
        (AppSound.trap, 3 * hop),
      ]);
      expect(cues(told, walking, animate: false), [
        (AppSound.hop, 0),
        (AppSound.trap, 0),
      ]);
    });

    test('a Shortcut slides, without the last walk’s news', () {
      final s = rush(
        match()
            .note(const RushNote(RushNoteKind.trapSprung, RushState.you))
            .note(const RushNote(RushNoteKind.moved, RushState.you)),
      );
      expect(
        cues(
          s,
          s.copyWith(
            phase: RushPhase.moving,
            walk: walk([5], RushWalkKind.shortcut),
          ),
        ),
        [(AppSound.shortcut, 0)],
      );
    });

    test('coins are yours, finals week rings', () {
      final s = rush(match());
      List<(AppSound, int)> note(RushNote note) =>
          cues(s, s.copyWith(match: s.match.note(note)));
      expect(
        note(const RushNote(RushNoteKind.examHall, RushState.you, amount: 1)),
        [(AppSound.coin, 0)],
      );
      expect(
        note(const RushNote(RushNoteKind.examHall, RushState.you)),
        isEmpty,
      );
      expect(
        note(const RushNote(RushNoteKind.examHall, 'mika', amount: 1)),
        isEmpty,
      );
      expect(note(const RushNote(RushNoteKind.finalsWeek, 'mika')), [
        (AppSound.schoolBell, 0),
      ]);
    });

    test('the end: first place or not', () {
      final s = rush(match());
      RushState end(int credits) => s.copyWith(
        phase: RushPhase.finished,
        match: match().copyWith(
          players: [
            you,
            mika.copyWith(credits: credits),
          ],
        ),
      );
      expect(cues(s, end(0)), [(AppSound.victory, 0)]);
      expect(cues(s, end(2)), [(AppSound.defeat, 0)]);
      expect(cues(end(0), end(0).copyWith(rewardFailed: true)), isEmpty);
    });
  });

  group('a quiz', () {
    QuizRun run(AttemptKind kind) => QuizRun(
      attempt: Attempt(
        id: 'run',
        quizId: 'q',
        kind: kind,
        mode: GameMode.reviewerQuest,
        startedAt: DateTime(2026),
        total: questions.length,
      ),
      quiz: const Quiz(
        id: 'q',
        title: 'Quiz',
        classCode: 'ITE16',
        questionCount: 1,
        difficulty: Difficulty.mixed,
      ),
      questions: questions,
      askBeforeReveal: true,
    );
    List<(AppSound, int)> cues(QuizRun a, QuizRun b) =>
        _heard(QuizRunSounds.cuesOf(a, b));

    test('picks, feedback and the end', () {
      final r = run(AttemptKind.game);
      expect(cues(r, r.copyWith(selected: 0)), [(AppSound.tap, 0)]);
      expect(cues(r, r.copyWith(phase: QuizRunPhase.correct)), [
        (AppSound.correct, 0),
      ]);
      final wrong = r.copyWith(phase: QuizRunPhase.wrong);
      expect(cues(r, wrong), [(AppSound.wrong, 0)]);
      expect(cues(r, r.copyWith(phase: QuizRunPhase.revealed)), [
        (AppSound.wrong, 0),
      ]);
      expect(cues(wrong, wrong.copyWith(phase: QuizRunPhase.revealed)), [
        (AppSound.tap, 0),
      ]);
      final out = r.copyWith(phase: QuizRunPhase.outOfHearts);
      expect(cues(r, out), [(AppSound.defeat, 0)]);
      expect(cues(out, out.copyWith(finished: r.attempt)), isEmpty);
      expect(cues(r, r.copyWith(finished: r.attempt)), [(AppSound.victory, 0)]);
    });

    test('an assigned quiz tells nothing', () {
      final r = run(AttemptKind.assigned);
      for (var i = 0; i < questions.first.options.length; i++) {
        expect(cues(r, r.copyWith(selected: i)), [(AppSound.tap, 0)]);
      }
      expect(cues(r, r.copyWith(finished: r.attempt)), [(AppSound.tap, 0)]);
    });
  });
}
