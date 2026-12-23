import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';

/// Where starting a generated quiz stands.
final class GeneratedQuizStart {
  const GeneratedQuizStart({this.quizId, this.starting = false});

  /// The quiz being started, or the one that last failed to start.
  final String? quizId;

  /// A run is being started: further taps wait.
  final bool starting;

  /// The last start of [quizId] failed; starting again tries again.
  bool get failed => quizId != null && !starting;
}

/// Starts a run of an AI-generated quiz as a generated quiz (QS1: no hearts,
/// a tap checks, no score at the end), from CS5 "Your quizzes" and 118 "Take
/// quiz now".
///
/// One start runs at a time, so a double tap starts one run. A failed start
/// is [GeneratedQuizStart.failed] until the next one. An answer that comes
/// back after the page is gone is dropped.
class GeneratedQuizStarter extends Notifier<GeneratedQuizStart> {
  /// The notice a page shows after a failed start. Provisional: the design
  /// has no copy for it.
  static const failureTitle = "Couldn't start the quiz";
  static const failureMessage = 'Check your connection and try again.';

  @override
  GeneratedQuizStart build() => const GeneratedQuizStart();

  /// Starts a run of [quizId] and returns its attempt id, or null when it
  /// failed or another start is running.
  Future<String?> start(String quizId) async {
    if (state.starting) return null;
    state = GeneratedQuizStart(quizId: quizId, starting: true);
    try {
      final attempt = await ref
          .read(attemptRepositoryProvider)
          .startAttempt(
            quizId: quizId,
            mode: GameMode.standard,
            settings: const GameSettings(),
            kind: AttemptKind.generated,
          );
      if (!ref.mounted) return null;
      state = const GeneratedQuizStart();
      return attempt.id;
    } on Object {
      if (ref.mounted) state = GeneratedQuizStart(quizId: quizId);
      return null;
    }
  }
}

final generatedQuizStarterProvider =
    NotifierProvider.autoDispose<GeneratedQuizStarter, GeneratedQuizStart>(
      GeneratedQuizStarter.new,
    );
