import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'missed_answer.dart';

/// A Streak Run power-up (PP6): each costs [StreakRunRules.powerCost] run
/// points and is used at most once a run.
enum StreakPower {
  fiftyFifty('50/50'),
  moreTime('+10 sec'),
  skip('Skip');

  const StreakPower(this.label);

  final String label;
}

/// The rules of a run. PP6/PP7 show the parts (3 lives, "9 seconds left ·
/// 7 of 20", "Combo x3", "10 pts" power-ups, XP turned into study points)
/// but not the numbers behind them; these are assumed (INC-101).
abstract final class StreakRunRules {
  static const lives = 3;
  static const secondsPerQuestion = 15;
  static const maxQuestions = 20;

  /// Points for a correct answer, times the combo up to [comboCap].
  static const pointsPerCorrect = 50;
  static const comboCap = 5;

  /// Points for a right answer that makes the combo [combo].
  static int pointsFor(int combo) =>
      pointsPerCorrect * (combo < comboCap ? combo : comboCap);

  static const powerCost = 10;
  static const moreTimeSeconds = 10;

  /// Run points per XP, and XP per study point ("124 XP converted to 12
  /// study points").
  static const pointsPerXp = 10;
  static const xpPerStudyPoint = 10;
}

/// Where a run stands: the question on screen, lives, combo, score and
/// the clock; then, once [finished], the results (PP7).
final class StreakRunState {
  const StreakRunState({
    required this.questions,
    required this.previousBest,
    this.index = 0,
    this.lives = StreakRunRules.lives,
    this.combo = 0,
    this.bestCombo = 0,
    this.score = 0,
    this.secondsLeft = StreakRunRules.secondsPerQuestion,
    this.picked = noPick,
    this.timedOut = false,
    this.hidden = const {},
    this.used = const {},
    this.missed = const [],
    this.finished = false,
    this.best,
    this.saveFailed = false,
  });

  /// [picked] before an answer.
  static const noPick = -1;

  final List<Question> questions;

  /// The best score before this run.
  final int previousBest;
  final int index;
  final int lives;
  final int combo;
  final int bestCombo;
  final int score;
  final int secondsLeft;

  /// The option tapped for the current question, or [noPick].
  final int picked;

  /// The clock ran out on the current question.
  final bool timedOut;

  /// Options 50/50 took away from the current question.
  final Set<int> hidden;
  final Set<StreakPower> used;

  /// Questions answered wrong or timed out, in order, with what was
  /// picked.
  final List<MissedQuestion> missed;
  final bool finished;

  /// The best score after the run was saved; null until then.
  final int? best;

  /// Saving the score or adding the points failed.
  final bool saveFailed;

  Question get question => questions[index];

  /// The current question has its answer (or ran out of time).
  bool get answered => picked != noPick || timedOut;

  int get xp => score ~/ StreakRunRules.pointsPerXp;
  int get studyPoints => xp ~/ StreakRunRules.xpPerStudyPoint;

  /// The run ended because the lives ran out.
  bool get outOfLives => lives == 0;

  bool canUse(StreakPower power) =>
      !finished &&
      !answered &&
      !used.contains(power) &&
      score >= StreakRunRules.powerCost &&
      (power != StreakPower.fiftyFifty || question.options.length > 2);

  StreakRunState copyWith({
    int? index,
    int? lives,
    int? combo,
    int? bestCombo,
    int? score,
    int? secondsLeft,
    int? picked,
    bool? timedOut,
    Set<int>? hidden,
    Set<StreakPower>? used,
    List<MissedQuestion>? missed,
    bool? finished,
    int? best,
    bool? saveFailed,
  }) {
    return StreakRunState(
      questions: questions,
      previousBest: previousBest,
      index: index ?? this.index,
      lives: lives ?? this.lives,
      combo: combo ?? this.combo,
      bestCombo: bestCombo ?? this.bestCombo,
      score: score ?? this.score,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      picked: picked ?? this.picked,
      timedOut: timedOut ?? this.timedOut,
      hidden: hidden ?? this.hidden,
      used: used ?? this.used,
      missed: missed ?? this.missed,
      finished: finished ?? this.finished,
      best: best ?? this.best,
      saveFailed: saveFailed ?? this.saveFailed,
    );
  }
}

/// Runs a Streak Run on a quiz's questions (PP6) and keeps its results
/// (PP7). The screen drives the clock with [tick] and moves on with [next]
/// after showing an answer. At the end the score is saved and the XP turned
/// into study points; [restart] plays again.
class StreakRunController extends AsyncNotifier<StreakRunState> {
  StreakRunController(this.quizId);

  final String quizId;

  @override
  Future<StreakRunState> build() async {
    final results = await Future.wait<Object>([
      ref.watch(quizRepositoryProvider).fetchQuestions(quizId),
      ref.watch(gameRepositoryProvider).fetchStreakRunBest(),
    ]);
    final questions = results[0] as List<Question>;
    return StreakRunState(
      questions: questions.take(StreakRunRules.maxQuestions).toList(),
      previousBest: results[1] as int,
    );
  }

  StreakRunState? get _playing {
    final run = state.value;
    if (run == null || run.finished || run.questions.isEmpty) return null;
    return run;
  }

  /// Answers the current question with option [option].
  void answer(int option) {
    final run = _playing;
    if (run == null || run.answered || run.hidden.contains(option)) return;
    if (option == run.question.correctIndex) {
      final combo = run.combo + 1;
      state = AsyncData(
        run.copyWith(
          picked: option,
          combo: combo,
          bestCombo: combo > run.bestCombo ? combo : run.bestCombo,
          score: run.score + StreakRunRules.pointsFor(combo),
        ),
      );
    } else {
      final given = run.question.options[option];
      state = AsyncData(_miss(run, given).copyWith(picked: option));
    }
  }

  /// One second passes; at zero the question counts as missed.
  void tick() {
    final run = _playing;
    if (run == null || run.answered) return;
    final left = run.secondsLeft - 1;
    state = AsyncData(
      left > 0
          ? run.copyWith(secondsLeft: left)
          : _miss(run, null).copyWith(secondsLeft: 0, timedOut: true),
    );
  }

  StreakRunState _miss(StreakRunState run, String? given) => run.copyWith(
    lives: run.lives - 1,
    combo: 0,
    missed: [
      ...run.missed,
      MissedQuestion(run.question, given: given),
    ],
  );

  /// After an answer: the next question, or the results.
  Future<void> next() async {
    final run = _playing;
    if (run == null || !run.answered) return;
    await _advance(run);
  }

  Future<void> _advance(StreakRunState run) async {
    if (run.outOfLives || run.index + 1 >= run.questions.length) {
      await _finish(run);
      return;
    }
    state = AsyncData(
      run.copyWith(
        index: run.index + 1,
        picked: StreakRunState.noPick,
        timedOut: false,
        hidden: const {},
        secondsLeft: StreakRunRules.secondsPerQuestion,
      ),
    );
  }

  /// Spends run points on [power].
  Future<void> use(StreakPower power) async {
    final run = _playing;
    if (run == null || !run.canUse(power)) return;
    final paid = run.copyWith(
      score: run.score - StreakRunRules.powerCost,
      used: {...run.used, power},
    );
    switch (power) {
      case StreakPower.fiftyFifty:
        final q = run.question;
        final wrong = [
          for (var i = 0; i < q.options.length; i++)
            if (i != q.correctIndex) i,
        ];
        state = AsyncData(paid.copyWith(hidden: wrong.take(2).toSet()));
      case StreakPower.moreTime:
        state = AsyncData(
          paid.copyWith(
            secondsLeft: run.secondsLeft + StreakRunRules.moreTimeSeconds,
          ),
        );
      case StreakPower.skip:
        await _advance(paid);
    }
  }

  Future<void> _finish(StreakRunState run) async {
    final done = run.copyWith(finished: true);
    state = AsyncData(done);
    unawaited(bankMisses(ref, quizId, done.missed.map((m) => m.question)));
    try {
      final best = await ref
          .read(gameRepositoryProvider)
          .saveStreakRunScore(run.score);
      if (done.xp > 0) {
        await ref
            .read(walletRepositoryProvider)
            .earn(studyPoints: done.studyPoints, xp: done.xp);
        ref.invalidate(walletProvider);
      }
      if (!ref.mounted) return;
      state = AsyncData(done.copyWith(best: best));
    } on RepositoryException {
      if (!ref.mounted) return;
      state = AsyncData(done.copyWith(saveFailed: true));
    }
  }

  /// Plays again: new lives and clock, and the best score as it is now.
  void restart() => ref.invalidateSelf();
}

final streakRunControllerProvider = AsyncNotifierProvider.autoDispose
    .family<StreakRunController, StreakRunState, String>(
      StreakRunController.new,
    );

/// Whether the run's clock ticks. Tests and renders turn it off and call
/// [StreakRunController.tick] themselves.
final streakRunClockProvider = Provider<bool>((_) => true);
