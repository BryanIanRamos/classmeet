import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../application/manual_quiz_controller.dart';
import '../widgets/manual_question_actions_sheet.dart';
import '../widgets/manual_question_tile.dart';
import '../widgets/manual_quiz_field_row.dart';

/// The manual quiz editor (v2 CP1, `/create/manual`; editing a saved one at
/// `/create/manual/edit/:quizId`, D-41): the Manual quiz tool of the Create
/// sheet and screen (119–121), "Edit quiz" on a manual quiz's setup, and
/// "Edit quiz" on Quiz insights for any quiz the student made (GAP-57).
///
/// A status page: a Sage card ("CREATE WITHOUT AI", "New manual quiz" or
/// "Edit quiz", how it works, the pen over a line), the "Quiz title"
/// field written in place, then the questions ([ManualQuestionTile]: a tap
/// opens the question page, "more" moves or removes it) and "Add question"
/// (a blank question of the last one's type, opened at once; up to
/// [ManualQuizDraft.maxQuestions]). CP1 draws one question written in place
/// (INC-48); the list is D-41's (INC-113). "Preview quiz" (→ CP2) over
/// "Save draft" ("Save changes" when editing) are pinned at the bottom.
///
/// Both need a title and only playable questions; a line under the list
/// says so. Missing fields (INC-116): both buttons can always be tapped
/// (not while a save runs); with something missing they do nothing but
/// mark it: the title row gets an Ember border and [titleMissing] under it,
/// no questions puts [questionsMissing] under "No questions yet", each
/// unfinished question's tile turns Ember ([ManualQuestionTile.marked]),
/// and the line under the list turns Ember; the page scrolls to the first
/// (the cursor goes in the title). Marks go as things are filled. Saving
/// opens "Quiz saved" (CP3), as the prototype
/// links it (INC-79); a failed save shows a notice over the fields. Back
/// returns to where the editor was opened, dropping what was written. An
/// edited quiz loads under a loader; a failed load (or a quiz not written
/// by hand) shows an [ErrorState] with a retry.
class ManualQuizEditorScreen extends ConsumerStatefulWidget {
  const ManualQuizEditorScreen({super.key, this.quizId});

  /// The manual quiz being edited; null for a new one.
  final String? quizId;

  static const title = 'Manual quiz editor';
  static const eyebrow = 'CREATE WITHOUT AI';
  static const heading = 'New manual quiz';
  static const editHeading = 'Edit quiz';
  static const body =
      'Write the question, add answer choices, and mark the correct option.';
  static const previewLabel = 'Preview quiz';
  static const saveDraftLabel = 'Save draft';
  static const saveChangesLabel = 'Save changes';

  static const titleLabel = 'Quiz title';
  static const addQuestionLabel = 'Add question';

  /// What an empty field says. Provisional: CP1 draws filled fields.
  static const titleHint = 'Name your quiz';

  /// Before the first question. Provisional (D-41).
  static const noQuestionsTitle = 'No questions yet';
  static const noQuestionsMessage =
      'Add multiple choice, true or false, identification or fill-in-the-'
      'blank questions.';

  /// Under the list while the quiz cannot be saved yet. Provisional.
  static const unfinishedNote =
      'Give the quiz a title and finish every question to preview or save '
      'it.';

  static const titleMissing = 'Add a title for your quiz.';
  static const questionsMissing = 'Add at least one question.';

  /// Under the list when it is full.
  static const fullNote =
      'A quiz holds up to ${ManualQuizDraft.maxQuestions} questions.';

  /// The save notice (shared with the preview, CP2).
  static const saveFailedTitle = "Couldn't save your quiz";
  static const saveFailedMessage = 'Check your connection and try again.';

  static const addQuestionKey = ValueKey('manual-add-question');

  @override
  ConsumerState<ManualQuizEditorScreen> createState() =>
      _ManualQuizEditorScreenState();
}

class _ManualQuizEditorScreenState
    extends ConsumerState<ManualQuizEditorScreen> {
  /// Set once the quiz is loaded (at once for a new quiz).
  TextEditingController? _title;

  final _titleFocus = FocusNode();

  /// Where the page scrolls to for each missing thing.
  final _titleAnchor = GlobalKey();
  final _questionsAnchor = GlobalKey();
  final _unfinishedAnchor = GlobalKey();

  ManualQuizController get _controller =>
      ref.read(manualQuizControllerProvider(widget.quizId).notifier);

  @override
  void dispose() {
    _title?.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.create);
    }
  }

  void _openQuestion(int index) {
    FocusScope.of(context).unfocus();
    unawaited(
      context.push<void>(
        Routes.manualQuestion(index + 1, quizId: widget.quizId),
      ),
    );
  }

  void _addQuestion() {
    final index = _controller.addQuestion();
    if (index != null) _openQuestion(index);
  }

  Future<void> _more(int index, int count) async {
    FocusScope.of(context).unfocus();
    final action = await showManualQuestionActions(
      context,
      number: index + 1,
      canMoveUp: index > 0,
      canMoveDown: index < count - 1,
    );
    switch (action) {
      case ManualQuestionAction.moveUp:
        _controller.moveQuestion(index, -1);
      case ManualQuestionAction.moveDown:
        _controller.moveQuestion(index, 1);
      case ManualQuestionAction.remove:
        _controller.removeQuestion(index);
      case null:
        break;
    }
  }

  void _preview() {
    FocusScope.of(context).unfocus();
    if (_controller.markMissing()) {
      unawaited(_showMissing());
      return;
    }
    unawaited(context.push<void>(Routes.manualQuizPreviewOf(widget.quizId)));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final quiz = await _controller.save();
    if (!mounted) return;
    if (quiz == null) return _showMissing();
    context.go(Routes.manualQuizSaved(quiz.id));
  }

  /// Scrolls to the first thing found missing; a missing title gets the
  /// cursor.
  Future<void> _showMissing() async {
    final missing = ref
        .read(manualQuizControllerProvider(widget.quizId))
        .value
        ?.missing;
    if (missing == null || missing.isEmpty) return;
    // The marks are drawn first.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final first = missing.first;
    final target = switch (first) {
      ManualQuizDraftField.title => _titleAnchor,
      ManualQuizDraftField.questions => _questionsAnchor,
      ManualQuizDraftField.unfinished => _unfinishedAnchor,
    }.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
    }
    if (mounted && first == ManualQuizDraftField.title) {
      _titleFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = manualQuizControllerProvider(widget.quizId);
    final async = ref.watch(provider);
    final editing = widget.quizId != null;
    final card = AppStatusCard(
      eyebrow: ManualQuizEditorScreen.eyebrow,
      title: editing
          ? ManualQuizEditorScreen.editHeading
          : ManualQuizEditorScreen.heading,
      body: ManualQuizEditorScreen.body,
      icon: AppIcons.penLine,
    );
    final saveLabel = editing
        ? ManualQuizEditorScreen.saveChangesLabel
        : ManualQuizEditorScreen.saveDraftLabel;

    final state = async.value;
    if (state == null) {
      return StatusScaffold(
        title: ManualQuizEditorScreen.title,
        onBack: _back,
        card: async.hasError && !async.isLoading
            ? ErrorState(onRetry: () => ref.invalidate(provider))
            : const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: AppLoader()),
              ),
      );
    }
    final title = _title ??= TextEditingController(text: state.title);
    final questions = state.questions;
    final missing = state.missing;
    final firstUnfinished = missing.contains(ManualQuizDraftField.unfinished)
        ? questions.indexWhere((q) => !q.isComplete)
        : -1;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: StatusScaffold(
        title: ManualQuizEditorScreen.title,
        onBack: _back,
        card: card,
        primaryLabel: ManualQuizEditorScreen.previewLabel,
        onPrimary: state.saving ? null : _preview,
        secondaryLabel: saveLabel,
        onSecondary: state.saving ? null : _save,
        children: [
          if (state.saveFailed)
            const AppAlert(
              tone: AppAlertTone.error,
              title: ManualQuizEditorScreen.saveFailedTitle,
              message: ManualQuizEditorScreen.saveFailedMessage,
            ),
          KeyedSubtree(
            key: _titleAnchor,
            child: ManualQuizFieldRow(
              key: const ValueKey('manual-title'),
              label: ManualQuizEditorScreen.titleLabel,
              hint: ManualQuizEditorScreen.titleHint,
              controller: title,
              focusNode: _titleFocus,
              onChanged: _controller.setTitle,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              errorText: missing.contains(ManualQuizDraftField.title)
                  ? ManualQuizEditorScreen.titleMissing
                  : null,
            ),
          ),
          if (questions.isEmpty)
            Column(
              key: _questionsAnchor,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const EmptyState(
                  title: ManualQuizEditorScreen.noQuestionsTitle,
                  message: ManualQuizEditorScreen.noQuestionsMessage,
                ),
                if (missing.contains(ManualQuizDraftField.questions))
                  const _Note(
                    ManualQuizEditorScreen.questionsMissing,
                    warning: true,
                  ),
              ],
            ),
          for (final (i, question) in questions.indexed)
            KeyedSubtree(
              key: i == firstUnfinished ? _unfinishedAnchor : null,
              child: ManualQuestionTile(
                key: ValueKey('manual-question-$i'),
                number: i + 1,
                question: question,
                onTap: () => _openQuestion(i),
                onMore: () => _more(i, questions.length),
                marked: firstUnfinished >= 0 && !question.isComplete,
              ),
            ),
          AppButton(
            key: ManualQuizEditorScreen.addQuestionKey,
            label: ManualQuizEditorScreen.addQuestionLabel,
            leadingIcon: AppIcons.plus,
            onPressed: state.canAddQuestion ? _addQuestion : null,
            size: AppButtonSize.medium,
            style: AppButtonStyle.outline,
            expand: true,
          ),
          if (!state.canAddQuestion)
            const _Note(ManualQuizEditorScreen.fullNote)
          else if (questions.isNotEmpty && !state.draft.isComplete)
            _Note(
              ManualQuizEditorScreen.unfinishedNote,
              warning: state.showMissing,
            ),
        ],
      ),
    );
  }
}

/// A C1 line under the list: Grey-400, or Ember-700 as a [warning].
class _Note extends StatelessWidget {
  const _Note(this.text, {this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTypography.c1.copyWith(
      color: warning ? AppColors.ember700 : context.colors.textGrey,
    ),
  );
}
