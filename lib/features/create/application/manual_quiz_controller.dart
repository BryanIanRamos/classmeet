import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../play/application/boss_fight_controller.dart';
import '../../play/application/play_providers.dart';

/// What the manual quiz builder (CP1, the question page, CP2) shares
/// (D-41): the title and the questions as written, and where saving stands.
final class ManualQuizState {
  const ManualQuizState({
    this.title = '',
    this.questions = const [],
    this.saving = false,
    this.saveFailed = false,
    this.showMissing = false,
  });

  final String title;
  final List<ManualQuestion> questions;

  /// The quiz is being saved.
  final bool saving;

  /// The last save failed; the pages say so and saving works again.
  final bool saveFailed;

  /// Preview or save was tapped while something was missing: the editor
  /// marks what ([missing]) from then on.
  final bool showMissing;

  /// What the editor marks as missing: nothing until preview or save was
  /// tapped.
  List<ManualQuizDraftField> get missing =>
      showMissing ? draft.missing : const [];

  /// The quiz as it would be saved.
  ManualQuizDraft get draft =>
      ManualQuizDraft(title: title, questions: questions);

  /// Preview and save need a title, playable questions and no save running.
  bool get canSave => !saving && draft.isComplete;

  /// Another question fits ([ManualQuizDraft.maxQuestions]).
  bool get canAddQuestion => questions.length < ManualQuizDraft.maxQuestions;

  ManualQuizState copyWith({
    String? title,
    List<ManualQuestion>? questions,
    bool? saving,
    bool? saveFailed,
    bool? showMissing,
  }) => ManualQuizState(
    title: title ?? this.title,
    questions: questions ?? this.questions,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    showMissing: showMissing ?? this.showMissing,
  );
}

/// Drives the manual quiz builder (CP1–CP3, D-41) for a new quiz ([quizId]
/// null) or for the student's manual quiz [quizId] ("Edit quiz"), which
/// loads its title and questions first; a quiz not written by hand fails
/// to load.
///
/// The editor, the question page and the preview pushed over it read the
/// same state, so each finds the fields as they were. Edits clear a failed
/// save. [save] writes the quiz through `CreateRepository.saveManualQuiz`
/// or `updateManualQuiz` (free, no Talons) and returns it, or null when the
/// quiz is not complete, a save runs, or it failed
/// ([ManualQuizState.saveFailed]). The provider stays alive until the write
/// is done; "My quizzes" and the quiz's own pages reload.
class ManualQuizController extends AsyncNotifier<ManualQuizState> {
  ManualQuizController(this.quizId);

  final String? quizId;

  @override
  Future<ManualQuizState> build() async {
    final quizId = this.quizId;
    if (quizId == null) return const ManualQuizState();
    final quizzes = ref.watch(quizRepositoryProvider);
    final (quiz, questions) = await (
      quizzes.fetchQuiz(quizId),
      quizzes.fetchQuestions(quizId),
    ).wait;
    if (!quiz.isManual) {
      throw RepositoryException('Quiz "$quizId" is not a manual quiz');
    }
    return ManualQuizState(
      title: quiz.title,
      questions: [for (final q in questions) ManualQuestion.fromQuestion(q)],
    );
  }

  void setTitle(String title) => _edit((s) => s.copyWith(title: title));

  /// Adds a blank question at the end, of the last question's type (multiple
  /// choice first), and returns its index; null when the quiz is full or
  /// not loaded.
  int? addQuestion() {
    final current = state.value;
    if (current == null || !current.canAddQuestion) return null;
    final type = current.questions.isEmpty
        ? QuestionType.multipleChoice
        : current.questions.last.type;
    _edit(
      (s) => s.copyWith(
        questions: [
          ...s.questions,
          ManualQuestion(type: type),
        ],
      ),
    );
    return current.questions.length;
  }

  /// Replaces the question at [index]; an index out of range is ignored.
  void updateQuestion(int index, ManualQuestion question) =>
      _editQuestions(index, (list) => list[index] = question);

  void removeQuestion(int index) =>
      _editQuestions(index, (list) => list.removeAt(index));

  /// Moves the question at [index] one place up ([by] -1) or down (+1).
  void moveQuestion(int index, int by) {
    final target = index + by;
    _editQuestions(index, (list) {
      if (target < 0 || target >= list.length) return;
      list.insert(target, list.removeAt(index));
    });
  }

  /// Removes the question at [index] when nothing is written in it: the
  /// question page calls this as it closes, so an added question left empty
  /// does not stay.
  void dropIfBlank(int index) {
    final questions = state.value?.questions;
    if (questions == null || index < 0 || index >= questions.length) return;
    if (questions[index].isBlank) removeQuestion(index);
  }

  void _editQuestions(int index, void Function(List<ManualQuestion>) change) {
    final questions = state.value?.questions;
    if (questions == null || index < 0 || index >= questions.length) return;
    final next = List.of(questions);
    change(next);
    _edit((s) => s.copyWith(questions: next));
  }

  void _edit(ManualQuizState Function(ManualQuizState) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(change(current).copyWith(saveFailed: false));
  }

  /// Tells the editor to mark what is missing; false when nothing is.
  bool markMissing() {
    final current = state.value;
    if (current == null || current.draft.isComplete) return false;
    state = AsyncData(current.copyWith(showMissing: true));
    return true;
  }

  /// Saves the quiz. When something is missing nothing is saved and the
  /// editor is told to mark it ([markMissing]).
  Future<Quiz?> save() async {
    final current = state.value;
    if (current == null || current.saving) return null;
    if (markMissing()) return null;
    final keepAlive = ref.keepAlive();
    state = AsyncData(current.copyWith(saving: true, saveFailed: false));
    try {
      final repository = ref.read(createRepositoryProvider);
      final quizId = this.quizId;
      final quiz = quizId == null
          ? await repository.saveManualQuiz(current.draft)
          : await repository.updateManualQuiz(quizId, current.draft);
      if (!ref.mounted) return null;
      ref.invalidate(myQuizzesProvider);
      if (quizId != null) {
        ref
          ..invalidate(quizProvider(quizId))
          ..invalidate(quizFormatCountsProvider(quizId))
          ..invalidate(bossFightHeartsProvider(quizId));
      }
      state = AsyncData(state.requireValue.copyWith(saving: false));
      return quiz;
    } on Object {
      if (ref.mounted) {
        state = AsyncData(
          state.requireValue.copyWith(saving: false, saveFailed: true),
        );
      }
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

/// The builder of a new manual quiz (null) or of the manual quiz with this
/// id.
final manualQuizControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ManualQuizController, ManualQuizState, String?>(
      ManualQuizController.new,
    );
