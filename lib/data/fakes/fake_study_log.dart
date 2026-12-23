import '../models/attempt.dart';

/// One answer the student gave in a quiz (D-46): when, in which quiz and
/// class, and whether it was right (a revealed answer counts as wrong).
final class LoggedAnswer {
  const LoggedAnswer({
    required this.at,
    required this.quizId,
    required this.quizTitle,
    required this.classCode,
    required this.questionId,
    required this.correct,
    this.topic,
  });

  final DateTime at;
  final String quizId;
  final String quizTitle;
  final String classCode;
  final String questionId;
  final bool correct;

  /// The question's own topic, when it has one.
  final String? topic;
}

/// The student's best finished run of a quiz, for their leaderboard row.
typedef BestRun = ({int correct, int total, Duration time});

/// What the student actually did while the app runs (D-46): the attempt
/// fake writes each quiz answer and finished quiz here, and the planner and
/// leaderboard fakes read it, so progress, mastery, the weekly recap and
/// the student's leaderboard row move as they study. In memory only (D-18).
class FakeStudyLog {
  final _answers = <LoggedAnswer>[];
  final _best = <String, BestRun>{};
  final _finished = <Attempt>[];

  /// Every logged answer, oldest first.
  List<LoggedAnswer> get answers => List.unmodifiable(_answers);

  /// Every finished quiz, oldest first.
  List<Attempt> get finished => List.unmodifiable(_finished);

  void addAnswer(LoggedAnswer answer) => _answers.add(answer);

  /// Notes a finished quiz [attempt]; it becomes the quiz's best run when
  /// it scores more, or the same in less time.
  void addFinished(Attempt attempt) {
    final end = attempt.finishedAt;
    if (end == null || attempt.total == 0) return;
    _finished.add(attempt);
    final run = (
      correct: attempt.correctCount,
      total: attempt.total,
      time: end.difference(attempt.startedAt),
    );
    final best = _best[attempt.quizId];
    if (best == null || _beats(run, best)) _best[attempt.quizId] = run;
  }

  /// The best run of [quizId] so far, or null before the student finished it.
  BestRun? bestOf(String quizId) => _best[quizId];

  static bool _beats(BestRun a, BestRun b) {
    final pa = a.correct / a.total;
    final pb = b.correct / b.total;
    if (pa != pb) return pa > pb;
    return a.time < b.time;
  }
}
