import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';
import 'mistake_bank_controller.dart';
import 'quiz_formats.dart';

/// Where the current question stands.
enum QuizRunPhase {
  /// Picking an answer (124).
  answering,

  /// The pick was wrong: try again or reveal (129).
  wrong,

  /// Answered right (125).
  correct,

  /// The answer is shown (126).
  revealed,

  /// The last heart is gone: the run is over (GAP-18).
  outOfHearts,

  /// Every question of an assigned quiz is answered: review the attempt and
  /// submit it, or go over the answers again (AQ3).
  review,
}

/// A play-through of a quiz as the question screen shows it (124-126, 129).
final class QuizRun {
  const QuizRun({
    required this.attempt,
    required this.quiz,
    required this.questions,
    required this.askBeforeReveal,
    this.index = 0,
    this.selected,
    this.typed = '',
    this.phase = QuizRunPhase.answering,
    this.tries = 0,
    this.saving = false,
    this.saveFailed = false,
    this.finished,
  });

  final Attempt attempt;
  final Quiz quiz;
  final List<Question> questions;

  /// Zero-based position in [questions].
  final int index;

  /// The option picked for this question, or null.
  final int? selected;

  /// The typed answer of an identification question (GAP-16).
  final String typed;

  final QuizRunPhase phase;

  /// Answers checked for this question so far.
  final int tries;

  /// A wrong answer asks first (129); off once the student ticked "Don't ask
  /// again for this quiz", or when the game settings (123) say so.
  final bool askBeforeReveal;

  /// An answer or the end of the run is being saved: the buttons wait.
  final bool saving;

  /// Saving failed; the same button tries again.
  final bool saveFailed;

  /// The scored attempt once the run is over (132).
  final Attempt? finished;

  /// What a right first answer is worth ("+10 points", 125).
  static const pointsPerAnswer = 10;

  bool get hasQuestions => questions.isNotEmpty;

  /// The question shown. Only valid when [hasQuestions].
  Question get question => questions[index];

  /// "Question 1 of 20" counts from 1.
  int get number => index + 1;
  int get total => questions.length;
  bool get isLast => index >= questions.length - 1;
  int get heartsLeft => attempt.heartsLeft;
  GameMode get mode => attempt.mode;

  /// A game, a generated quiz, mistake practice, a reader quiz or an
  /// assigned quiz.
  AttemptKind get kind => attempt.kind;

  /// The option recorded for [questionId], or null.
  int? pickOf(String questionId) {
    final pick = attempt.answers
        .where((a) => a.questionId == questionId)
        .firstOrNull
        ?.chosenIndex;
    return pick == null || pick < 0 ? null : pick;
  }

  /// Questions with an answer recorded (AQ3: "You answered 2 of 2").
  int get answeredCount {
    final ids = {for (final a in attempt.answers) a.questionId};
    return questions.where((q) => ids.contains(q.id)).length;
  }

  /// A tap on an option checks it at once (a generated quiz, QS1, and a
  /// reader quiz, RQ1); typed answers still wait for "Check answer".
  bool get checksOnTap => kind.checksOnTap && !isTyped;

  /// The question is answered in words, not picked: an identification or
  /// fill-in-the-blank question whose only option is the answer (RQ5, RQ6).
  bool get isTyped => hasQuestions && isTypedQuestion(question);

  static bool isTypedQuestion(Question question) =>
      (question.type == QuestionType.identification ||
          question.type == QuestionType.fillInTheBlanks) &&
      question.options.length == 1;

  bool get hasAnswer => isTyped ? typed.trim().isNotEmpty : selected != null;

  /// Options can be picked.
  bool get canAnswer =>
      hasQuestions &&
      phase == QuizRunPhase.answering &&
      !saving &&
      finished == null;
  bool get canCheck => canAnswer && hasAnswer;

  /// The question is over: "Next question" (or the results after the last).
  bool get canContinue =>
      hasQuestions &&
      !saving &&
      finished == null &&
      (phase == QuizRunPhase.correct || phase == QuizRunPhase.revealed);

  /// Points for this question: [pointsPerAnswer] for a right first answer.
  int get pointsEarned =>
      phase == QuizRunPhase.correct && tries == 1 ? pointsPerAnswer : 0;

  /// The answer given is right.
  bool get isCorrect => isTyped
      ? sameAnswer(typed, question.options.first)
      : selected == question.correctIndex;

  /// The answer in words, for "Your answer" (129) and "Correct answer" (126).
  String get answerText => isTyped
      ? typed.trim()
      : selected == null
      ? ''
      : question.options[selected!];
  String get correctText =>
      question.options[question.correctIndex.clamp(
        0,
        question.options.length - 1,
      )];

  /// Typed answers match whatever their case and spacing.
  static bool sameAnswer(String a, String b) {
    String normal(String s) =>
        s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return normal(a) == normal(b);
  }

  /// The same run with the given fields replaced. It cannot clear [selected];
  /// [retry] and [advance] do that.
  QuizRun copyWith({
    Attempt? attempt,
    int? selected,
    String? typed,
    QuizRunPhase? phase,
    int? tries,
    bool? askBeforeReveal,
    bool? saving,
    bool? saveFailed,
    Attempt? finished,
  }) => QuizRun(
    attempt: attempt ?? this.attempt,
    quiz: quiz,
    questions: questions,
    index: index,
    selected: selected ?? this.selected,
    typed: typed ?? this.typed,
    phase: phase ?? this.phase,
    tries: tries ?? this.tries,
    askBeforeReveal: askBeforeReveal ?? this.askBeforeReveal,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    finished: finished ?? this.finished,
  );

  /// The same question again, with nothing picked.
  QuizRun retry() => QuizRun(
    attempt: attempt,
    quiz: quiz,
    questions: questions,
    index: index,
    tries: tries,
    askBeforeReveal: askBeforeReveal,
  );

  /// The next question, with nothing picked.
  QuizRun advance() => QuizRun(
    attempt: attempt,
    quiz: quiz,
    questions: questions,
    index: index + 1,
    askBeforeReveal: askBeforeReveal,
  );

  /// Question [index] of an assigned quiz, showing the option recorded for
  /// it, if any (going over the answers again, AQ3).
  QuizRun goTo(int index) => QuizRun(
    attempt: attempt,
    quiz: quiz,
    questions: questions,
    index: index,
    selected: pickOf(questions[index].id),
    askBeforeReveal: askBeforeReveal,
  );
}

/// Drives a quiz run (124-126, 129): pick, check, try again or reveal, next,
/// and the end.
///
/// Every checked answer is recorded through the attempt repository, which
/// takes a heart for a wrong one in a game and files it in the mistake bank.
/// In a game a wrong answer asks what to do ([QuizRunPhase.wrong]) or, when
/// the student does not want to be asked, shows the answer at once; a run
/// without hearts (generated, mistake practice, reader quiz) always shows it
/// at once. In a generated quiz and a reader quiz [select] checks the pick
/// straight away. With no hearts left the run is over
/// ([QuizRunPhase.outOfHearts]). After the last question (or out of
/// hearts) [finish] scores the attempt and refreshes the wallet.
///
/// An assigned quiz (AQ1–AQ4) shows no feedback: a tap records the pick and
/// goes on to the next question; after the last one the run is in
/// [QuizRunPhase.review] (AQ3), where [submit] ends it and
/// [reviewFromStart] goes over the answers again from question 1, each
/// showing its recorded pick (a new pick replaces it). [previous] steps
/// back a question (Back, as the prototype links AQ2 to AQ1 and AQ3 to AQ2).
///
/// One save runs at a time, so a double tap counts once, and a failed one sets
/// [QuizRun.saveFailed] and changes nothing else: the same button tries again.
/// The provider stays alive while a save runs, and answers that come back
/// after it is gone are dropped. Opening a run that has answers already goes
/// on with its first open question; a finished one is [QuizRun.finished] at
/// once.
class QuizRunController extends AsyncNotifier<QuizRun> {
  QuizRunController(this.attemptId);

  final String attemptId;

  @override
  Future<QuizRun> build() async {
    final attempts = ref.watch(attemptRepositoryProvider);
    final quizzes = ref.watch(quizRepositoryProvider);
    final attempt = await attempts.fetchAttempt(attemptId);
    final (quiz, written) = await (
      quizzes.fetchQuiz(attempt.quizId),
      quizzes.fetchQuestions(attempt.quizId),
    ).wait;
    // A Standard game in one question type asks them turned (D-37), the
    // same way each time the attempt is opened.
    final format = attempt.format;
    final questions = format == null
        ? written
        : QuizFormats.turn(written, format, QuizFormats.seedOf(attempt.id));
    // An assigned quiz shows no answers: any answer settles its question.
    final settled = {
      for (final a in attempt.answers)
        if (a.isCorrect || a.wasRevealed || !attempt.kind.revealsAnswers)
          a.questionId,
    };
    final open = questions.indexWhere((q) => !settled.contains(q.id));
    final over = attempt.finishedAt != null;
    return QuizRun(
      attempt: attempt,
      quiz: quiz,
      questions: questions,
      index: open < 0 ? (questions.isEmpty ? 0 : questions.length - 1) : open,
      askBeforeReveal: attempt.settings.askBeforeReveal,
      // Every question is answered, but the run was not ended yet.
      phase: !over && attempt.heartsLeft <= 0
          ? QuizRunPhase.outOfHearts
          : !over && open < 0 && questions.isNotEmpty
          ? (attempt.kind.revealsAnswers
                ? QuizRunPhase.revealed
                : QuizRunPhase.review)
          : QuizRunPhase.answering,
      tries: open < 0 || questions.isEmpty
          ? 0
          : attempt.answers
                    .where((a) => a.questionId == questions[open].id)
                    .firstOrNull
                    ?.tries ??
                0,
      finished: over ? attempt : null,
    );
  }

  QuizRun? get _run => state.value;

  void _set(QuizRun run) => state = AsyncData(run);

  /// Picks the option [index]; when the run [QuizRun.checksOnTap], this
  /// checks it too.
  void select(int index) {
    final run = _run;
    if (run == null || !run.canAnswer) return;
    _set(run.copyWith(selected: index));
    if (run.checksOnTap) unawaited(check());
  }

  /// The typed answer as it changes (GAP-16).
  void setTyped(String text) {
    final run = _run;
    if (run == null || !run.canAnswer) return;
    _set(run.copyWith(typed: text));
  }

  /// Saves through [save] with the buttons waiting; the run that [done] makes
  /// of the result is shown. Null when there is nothing to do.
  Future<void> _save(
    QuizRun run,
    Future<Attempt> Function() save,
    QuizRun Function(QuizRun run, Attempt attempt) done,
  ) async {
    _set(run.copyWith(saving: true, saveFailed: false));
    final link = ref.keepAlive();
    try {
      final attempt = await save();
      if (!ref.mounted) return;
      _set(done(run.copyWith(saving: false, saveFailed: false), attempt));
    } on Object {
      if (ref.mounted) _set(run.copyWith(saving: false, saveFailed: true));
    } finally {
      link.close();
    }
  }

  /// "Check answer" (124); in an assigned quiz, records the pick and goes on.
  Future<void> check() async {
    final run = _run;
    if (run == null || !run.canCheck) return;
    if (!run.kind.revealsAnswers) return _record(run);
    final correct = run.isCorrect;
    final tries = run.tries + 1;
    // Straight to the answer, in one save, when the student is not asked
    // (always in a run without hearts).
    final reveal = !correct && (!run.kind.hasHearts || !run.askBeforeReveal);
    final repository = ref.read(attemptRepositoryProvider);
    final answer = AnswerRecord(
      questionId: run.question.id,
      chosenIndex: run.selected ?? -1,
      isCorrect: correct,
      tries: tries,
    );
    await _save(
      run,
      () async {
        var attempt = await repository.recordAnswer(attemptId, answer);
        if (reveal && attempt.heartsLeft > 0) {
          attempt = await repository.recordAnswer(
            attemptId,
            answer.copyWith(wasRevealed: true),
          );
        }
        return attempt;
      },
      (run, attempt) => run.copyWith(
        attempt: attempt,
        tries: tries,
        phase: correct
            ? QuizRunPhase.correct
            : attempt.heartsLeft <= 0
            ? QuizRunPhase.outOfHearts
            : reveal
            ? QuizRunPhase.revealed
            : QuizRunPhase.wrong,
      ),
    );
  }

  /// An assigned quiz's answer: saved without feedback, then the next
  /// question (with its earlier pick, after [reviewFromStart]) or the review
  /// after the last (AQ1 → AQ2 → AQ3).
  Future<void> _record(QuizRun run) => _save(
    run,
    () => ref
        .read(attemptRepositoryProvider)
        .recordAnswer(
          attemptId,
          AnswerRecord(
            questionId: run.question.id,
            chosenIndex: run.selected ?? -1,
            isCorrect: run.isCorrect,
          ),
        ),
    (run, attempt) {
      final saved = run.copyWith(attempt: attempt);
      return run.isLast
          ? saved.copyWith(phase: QuizRunPhase.review)
          : saved.goTo(run.index + 1);
    },
  );

  /// "Review from question 1" (AQ3): the answers again from the first.
  void reviewFromStart() {
    final run = _run;
    if (run == null || run.phase != QuizRunPhase.review || run.saving) return;
    _set(run.goTo(0));
  }

  /// Back in an assigned quiz: from the review to the last question, or to
  /// the question before. False when there is nowhere to step back to (the
  /// first question, or another kind of run): the page is left.
  bool previous() {
    final run = _run;
    if (run == null ||
        run.kind.revealsAnswers ||
        run.saving ||
        run.finished != null) {
      return false;
    }
    if (run.phase == QuizRunPhase.review) {
      _set(run.goTo(run.questions.length - 1));
      return true;
    }
    if (run.index <= 0) return false;
    _set(run.goTo(run.index - 1));
    return true;
  }

  /// "Submit sample attempt" (AQ3): ends the assigned quiz (AQ4).
  Future<void> submit() async {
    final run = _run;
    if (run == null ||
        run.phase != QuizRunPhase.review ||
        run.saving ||
        run.finished != null) {
      return;
    }
    await _finish(run);
  }

  /// "Try again" (129): the same question, nothing picked.
  void tryAgain() {
    final run = _run;
    if (run == null || run.phase != QuizRunPhase.wrong || run.saving) return;
    _set(run.retry());
  }

  /// "Reveal answer & comments" (129). [dontAskAgain] is the sheet's checkbox:
  /// from now on wrong answers are revealed at once.
  Future<void> reveal({bool dontAskAgain = false}) async {
    final run = _run;
    if (run == null || run.phase != QuizRunPhase.wrong || run.saving) return;
    await _save(
      run,
      () => ref
          .read(attemptRepositoryProvider)
          .recordAnswer(
            attemptId,
            AnswerRecord(
              questionId: run.question.id,
              chosenIndex: run.selected ?? -1,
              isCorrect: false,
              tries: run.tries,
              wasRevealed: true,
            ),
          ),
      (run, attempt) => run.copyWith(
        attempt: attempt,
        phase: QuizRunPhase.revealed,
        askBeforeReveal: !dontAskAgain && run.askBeforeReveal,
      ),
    );
  }

  /// "Don't ask again for this quiz" ticked before "Try again" (129).
  void setAskBeforeReveal(bool ask) {
    final run = _run;
    if (run == null) return;
    _set(run.copyWith(askBeforeReveal: ask));
  }

  /// "Next question" (125, 126); ends the run after the last one.
  Future<void> next() async {
    final run = _run;
    if (run == null || !run.canContinue) return;
    if (run.isLast) return _finish(run);
    _set(run.advance());
  }

  /// Ends a run that is out of hearts.
  Future<void> finish() async {
    final run = _run;
    if (run == null ||
        run.phase != QuizRunPhase.outOfHearts ||
        run.saving ||
        run.finished != null) {
      return;
    }
    await _finish(run);
  }

  Future<void> _finish(QuizRun run) => _save(
    run,
    () => ref.read(attemptRepositoryProvider).finishAttempt(attemptId),
    (run, attempt) {
      // The points and XP are in the wallet now, and the answers changed the
      // Mistake Bank (misses, practice streaks): a bank page under the run
      // loads again.
      ref
        ..invalidate(walletProvider)
        ..invalidate(mistakeBankControllerProvider);
      return run.copyWith(attempt: attempt, finished: attempt);
    },
  );
}

final quizRunControllerProvider = AsyncNotifierProvider.autoDispose
    .family<QuizRunController, QuizRun, String>(QuizRunController.new);
