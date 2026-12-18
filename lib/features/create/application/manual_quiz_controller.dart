import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../play/application/play_providers.dart';

/// "Monitor · Printer · Speaker": the wrong choices as the student writes
/// them, split at commas, middle dots and line breaks. Blank parts, repeats
/// and the [correctAnswer] itself (case ignored) are left out, and at most
/// [ManualQuestion.maxWrongChoices] are kept.
List<String> parseOtherOptions(String text, {String correctAnswer = ''}) {
  final seen = {correctAnswer.trim().toLowerCase()};
  final options = <String>[];
  for (final part in text.split(RegExp('[,·\n]'))) {
    final option = part.trim();
    if (option.isEmpty || !seen.add(option.toLowerCase())) continue;
    options.add(option);
    if (options.length == ManualQuestion.maxWrongChoices) break;
  }
  return options;
}

/// What the manual quiz editor (CP1) and its preview (CP2) share: the fields
/// as written, and where saving stands.
final class ManualQuizState {
  const ManualQuizState({
    this.title = '',
    this.prompt = '',
    this.correctAnswer = '',
    this.otherOptionsText = '',
    this.saving = false,
    this.saveFailed = false,
  });

  final String title;
  final String prompt;
  final String correctAnswer;

  /// "Other options" as typed; [draft] splits it ([parseOtherOptions]).
  final String otherOptionsText;

  /// The quiz is being saved.
  final bool saving;

  /// The last save failed; the pages say so and saving works again.
  final bool saveFailed;

  /// The quiz as it would be saved.
  ManualQuizDraft get draft =>
      ManualQuizDraft(title: title, questions: [question]);

  /// The one question the fields write.
  ManualQuestion get question => ManualQuestion(
    prompt: prompt,
    answer: correctAnswer,
    wrongChoices: parseOtherOptions(
      otherOptionsText,
      correctAnswer: correctAnswer,
    ),
  );

  /// Preview, Save draft and Save quiz need a complete question and no save
  /// running.
  bool get canSave => !saving && draft.isComplete;

  ManualQuizState copyWith({
    String? title,
    String? prompt,
    String? correctAnswer,
    String? otherOptionsText,
    bool? saving,
    bool? saveFailed,
  }) => ManualQuizState(
    title: title ?? this.title,
    prompt: prompt ?? this.prompt,
    correctAnswer: correctAnswer ?? this.correctAnswer,
    otherOptionsText: otherOptionsText ?? this.otherOptionsText,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// Drives the manual quiz (CP1–CP3): keeps what the editor's fields say and
/// saves the quiz. The editor and the preview pushed over it read the same
/// state, so "Edit question" finds the fields as they were.
///
/// [save] writes the quiz through `CreateRepository.saveManualQuiz` (free,
/// no Talons) and returns it, or null when the question is not complete, a
/// save runs, or it failed ([ManualQuizState.saveFailed]; the next edit or
/// save clears it). The provider stays alive until the write is done, and
/// "My quizzes" reloads with the new quiz in it.
class ManualQuizController extends Notifier<ManualQuizState> {
  @override
  ManualQuizState build() => const ManualQuizState();

  void setTitle(String title) => _edit(state.copyWith(title: title));

  void setPrompt(String prompt) => _edit(state.copyWith(prompt: prompt));

  void setCorrectAnswer(String answer) =>
      _edit(state.copyWith(correctAnswer: answer));

  void setOtherOptions(String text) =>
      _edit(state.copyWith(otherOptionsText: text));

  void _edit(ManualQuizState next) {
    state = next.copyWith(saveFailed: false);
  }

  Future<Quiz?> save() async {
    final current = state;
    if (!current.canSave) return null;
    final keepAlive = ref.keepAlive();
    state = current.copyWith(saving: true, saveFailed: false);
    try {
      final quiz = await ref
          .read(createRepositoryProvider)
          .saveManualQuiz(current.draft);
      if (!ref.mounted) return null;
      ref.invalidate(myQuizzesProvider);
      state = state.copyWith(saving: false);
      return quiz;
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(saving: false, saveFailed: true);
      }
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

final manualQuizControllerProvider =
    NotifierProvider.autoDispose<ManualQuizController, ManualQuizState>(
      ManualQuizController.new,
    );
