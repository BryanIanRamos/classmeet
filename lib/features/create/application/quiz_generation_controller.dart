import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';

/// Where making the quiz stands (117).
final class QuizGenerationState {
  const QuizGenerationState({
    this.job,
    this.running = false,
    this.failed = false,
  });

  /// The last report; null before the first one.
  final GenerationJob? job;

  /// A generation is on its way.
  final bool running;

  /// It broke off (too few talons, a network error). Starting again retries.
  final bool failed;

  /// The step being worked on.
  GenerationStage get stage => job?.stage ?? GenerationStage.reading;

  /// The new quiz once it is saved, else null.
  String? get quizId =>
      stage == GenerationStage.done && !failed ? job?.quizId : null;
}

/// Makes a quiz through the create repository and follows its stages (117).
///
/// The repository spends the talons when a generation starts, so a running
/// one is never cancelled: leaving the screen lets it finish in the
/// background (the provider stays alive until then), and the quiz is there
/// afterwards. [start] while one runs for the screen does nothing, so a
/// rebuild or a double tap pays once. A stream that fails, reports a failure
/// or ends early sets [QuizGenerationState.failed].
class QuizGenerationController extends Notifier<QuizGenerationState> {
  StreamSubscription<GenerationJob>? _subscription;

  /// Counts the starts; only the current one's reports count.
  int _run = 0;

  @override
  QuizGenerationState build() {
    ref.onDispose(() => unawaited(_subscription?.cancel()));
    return const QuizGenerationState();
  }

  /// Starts making the quiz of [setup]; also the retry after a failure.
  void start(QuizSetup setup) {
    if (state.running) return;
    final run = ++_run;
    state = const QuizGenerationState(running: true);
    final link = ref.keepAlive();

    bool current() => ref.mounted && run == _run && state.running;

    void finish(QuizGenerationState result) {
      _subscription = null;
      state = result;
      // The talons are spent, also when it broke off half-way.
      ref.invalidate(walletProvider);
      link.close();
    }

    void fail() {
      if (current()) finish(QuizGenerationState(job: state.job, failed: true));
    }

    final Stream<GenerationJob> jobs;
    try {
      jobs = ref.read(createRepositoryProvider).generateQuiz(setup);
    } on Object {
      fail();
      return;
    }
    _subscription = jobs.listen(
      (job) {
        if (!current()) return;
        switch (job.stage) {
          case GenerationStage.failed:
            fail();
          case GenerationStage.done:
            finish(QuizGenerationState(job: job));
          case _:
            state = QuizGenerationState(job: job, running: true);
        }
      },
      onError: (Object error, StackTrace stack) => fail(),
      // Ended without a result.
      onDone: fail,
      cancelOnError: true,
    );
  }
}

/// The quiz that was made (118). An unknown id fails.
final createdQuizProvider = FutureProvider.autoDispose.family<Quiz, String>(
  (ref, quizId) => ref.watch(quizRepositoryProvider).fetchQuiz(quizId),
);

final quizGenerationProvider =
    NotifierProvider.autoDispose<QuizGenerationController, QuizGenerationState>(
      QuizGenerationController.new,
    );
