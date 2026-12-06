import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';

/// Starts an assigned quiz (AQ1): an [AttemptKind.assigned] run of the quiz
/// [quizId]. One start while its page is up; invalidating it starts again
/// (retry).
final assignedQuizStartProvider = FutureProvider.autoDispose
    .family<Attempt, String>(
      (ref, quizId) => ref
          .watch(attemptRepositoryProvider)
          .startAttempt(
            quizId: quizId,
            mode: GameMode.standard,
            settings: const GameSettings(),
            kind: AttemptKind.assigned,
          ),
    );
