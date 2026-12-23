import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/mistake.dart';
import '../../../data/providers.dart';

/// One missed question of the Mistake Bank, by question id (GAP-32).
final mistakeDetailProvider = FutureProvider.autoDispose
    .family<MistakeDetail, String>(
      (ref, questionId) =>
          ref.watch(mistakeRepositoryProvider).fetchMistake(questionId),
    );
