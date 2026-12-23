import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/reader.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';

/// The sentence the explain sheet (91) is about.
typedef ExplainRequest = ({String materialId, String text});

/// What the explain sheet shows: the last answer, what was asked for it,
/// and whether a new one is on its way or the last request failed.
final class ExplainSheetState {
  const ExplainSheetState({
    this.action = ExplainAction.explain,
    this.language = ExplainLanguage.english,
    this.simpler = false,
    this.answer,
    this.loading = false,
    this.failed = false,
  });

  /// Explain, or Example ("Give an example").
  final ExplainAction action;
  final ExplainLanguage language;

  /// "Even simpler" was asked for.
  final bool simpler;

  /// The last answer; it stays while a new one loads.
  final Explanation? answer;

  /// A request is on its way: the buttons and chips wait.
  final bool loading;

  /// The last request failed (for example, too few talons).
  final bool failed;

  ExplainSheetState copyWith({
    ExplainAction? action,
    ExplainLanguage? language,
    bool? simpler,
    Explanation? answer,
    bool? loading,
    bool? failed,
  }) => ExplainSheetState(
    action: action ?? this.action,
    language: language ?? this.language,
    simpler: simpler ?? this.simpler,
    answer: answer ?? this.answer,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
  );
}

/// Asks the AI repository about one sentence for the explain sheet (91).
///
/// Every answer costs talons (the repository spends them), so one request
/// runs at a time: [ask] while one is on its way does nothing, and a double
/// tap pays once. The provider stays alive until the request is done and the
/// wallet is refreshed ([walletProvider]), even if the sheet closed. A failed
/// request keeps the last answer and sets [ExplainSheetState.failed]; asking
/// again retries.
class ExplainController extends Notifier<ExplainSheetState> {
  ExplainController(this.request);

  final ExplainRequest request;

  @override
  ExplainSheetState build() => const ExplainSheetState();

  /// Asks again with any of [action], [language] or [simpler] changed;
  /// what is not given stays as last asked.
  Future<void> ask({
    ExplainAction? action,
    ExplainLanguage? language,
    bool? simpler,
  }) async {
    if (state.loading) return;
    final asked = state.copyWith(
      action: action,
      language: language,
      simpler: simpler,
      loading: true,
      failed: false,
    );
    state = asked;
    final keepAlive = ref.keepAlive();
    try {
      final answer = await ref
          .read(aiRepositoryProvider)
          .explain(
            materialId: request.materialId,
            text: request.text,
            action: asked.action,
            language: asked.language,
            simpler: asked.simpler,
          );
      if (!ref.mounted) return;
      state = asked.copyWith(answer: answer, loading: false);
      ref.invalidate(walletProvider);
    } on Object {
      if (!ref.mounted) return;
      state = asked.copyWith(loading: false, failed: true);
      // A failure may still have spent talons on a real backend.
      ref.invalidate(walletProvider);
    } finally {
      if (ref.mounted) keepAlive.close();
    }
  }
}

final explainControllerProvider = NotifierProvider.autoDispose
    .family<ExplainController, ExplainSheetState, ExplainRequest>(
      ExplainController.new,
    );
