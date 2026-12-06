import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/providers.dart';

/// What "Quiz me" asks about: a sentence ([text]) of the reviewer
/// [materialId].
typedef ReaderQuizRequest = ({String materialId, String text});

/// Starts "Quiz me" on a sentence of the reader (RQ1): the reader quiz run,
/// or null when there is no question to ask on that reviewer yet. One start
/// per request while its page is up; invalidating it starts again (retry).
final readerQuizStartProvider = FutureProvider.autoDispose
    .family<Attempt?, ReaderQuizRequest>(
      (ref, request) => ref
          .watch(attemptRepositoryProvider)
          .startReaderQuiz(materialId: request.materialId, text: request.text),
    );
