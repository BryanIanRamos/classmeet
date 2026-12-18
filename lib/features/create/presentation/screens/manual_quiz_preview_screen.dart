import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../application/manual_quiz_controller.dart';
import 'manual_quiz_editor_screen.dart';

/// The preview of a manual quiz (v2 CP2, `/create/manual/preview`; under
/// `/create/manual/edit/:quizId` when editing, D-41), from the editor's
/// "Preview quiz" (CP1).
///
/// A status page: a Sage card ("ONE QUESTION · MULTIPLE CHOICE", or "5
/// QUESTIONS · MIXED TYPES", the quiz's title, "Review your question before
/// saving.", the pen), then the questions. One question shows as drawn: the
/// question over its lettered choices ("A. Monitor   B. Printer" / "C.
/// Keyboard   D. Speaker") and the correct answer ("C. Keyboard"). More are
/// numbered rows whose caption ends with the answer (INC-113). "Save quiz"
/// (→ "Quiz saved", CP3) over "Edit question" ("Edit questions" for more;
/// → the editor, as it was).
///
/// Opened without a complete quiz (a link), it says there is nothing to
/// preview yet, with "Edit question". A failed save shows a notice over the
/// rows.
class ManualQuizPreviewScreen extends ConsumerWidget {
  const ManualQuizPreviewScreen({super.key, this.quizId});

  /// The manual quiz being edited; null for a new one.
  final String? quizId;

  static const title = 'Preview manual quiz';
  static const body = 'Review your question before saving.';
  static const bodyMany = 'Review your questions before saving.';
  static const correctLabel = 'Correct answer';
  static const saveLabel = 'Save quiz';
  static const editLabel = 'Edit question';
  static const editManyLabel = 'Edit questions';

  /// Opened with nothing written. Provisional.
  static const emptyTitle = 'Nothing to preview yet';
  static const emptyMessage = 'Write your question in the editor first.';

  /// "ONE QUESTION · MULTIPLE CHOICE", "3 QUESTIONS · TRUE OR FALSE", "5
  /// QUESTIONS · MIXED TYPES".
  static String eyebrowOf(ManualQuizDraft draft) {
    final count = draft.questions.length;
    final types = draft.types;
    final type = types.length == 1
        ? types.single.label.toUpperCase()
        : 'MIXED TYPES';
    return '${count == 1 ? 'ONE QUESTION' : '$count QUESTIONS'} · $type';
  }

  /// "A", "B", … for the choice at [index].
  static String letterOf(int index) => String.fromCharCode(0x41 + index);

  /// "A. Monitor   B. Printer⏎C. Keyboard   D. Speaker": two choices a line.
  static String choicesOf(List<String> options) {
    final labelled = [
      for (final (i, option) in options.indexed) '${letterOf(i)}. $option',
    ];
    return [
      for (var i = 0; i < labelled.length; i += 2)
        labelled.skip(i).take(2).join('   '),
    ].join('\n');
  }

  /// The correct answer: "C. Keyboard" for a choice, else the answer.
  static String answerOf(ManualQuestion question) => switch (question.type) {
    QuestionType.multipleChoice =>
      '${letterOf(question.correctIndex)}. ${question.answer.trim()}',
    _ => question.options[question.correctIndex],
  };

  /// A numbered row's caption: the choices (multiple choice) or the type,
  /// then the answer.
  static String captionOf(ManualQuestion question) => [
    if (question.type == QuestionType.multipleChoice)
      choicesOf(question.options)
    else
      question.type.label,
    'Answer: ${answerOf(question)}',
  ].join('\n');

  void _edit(BuildContext context) {
    final router = GoRouter.of(context);
    final editor = Routes.manualQuizOf(quizId);
    if (pageUnderIs(router, editor)) {
      router.pop();
    } else {
      router.go(editor);
    }
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final quiz = await ref
        .read(manualQuizControllerProvider(quizId).notifier)
        .save();
    if (quiz == null || !context.mounted) return;
    context.go(Routes.manualQuizSaved(quiz.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(manualQuizControllerProvider(quizId));
    final state = async.value;
    if (state == null) {
      return StatusScaffold(
        title: title,
        onBack: () => _edit(context),
        card: async.hasError && !async.isLoading
            ? ErrorState(
                onRetry: () =>
                    ref.invalidate(manualQuizControllerProvider(quizId)),
              )
            : const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: AppLoader()),
              ),
      );
    }
    final draft = state.draft;
    if (!draft.isComplete) {
      return StatusScaffold(
        title: title,
        onBack: () => _edit(context),
        card: const EmptyState(title: emptyTitle, message: emptyMessage),
        primaryLabel: editLabel,
        onPrimary: () => _edit(context),
      );
    }
    final questions = draft.questions;
    final single = questions.length == 1;
    return StatusScaffold(
      title: title,
      onBack: () => _edit(context),
      card: AppStatusCard(
        eyebrow: eyebrowOf(draft),
        title: draft.title.trim(),
        body: single ? body : bodyMany,
        icon: AppIcons.penLine,
      ),
      primaryLabel: saveLabel,
      onPrimary: state.canSave ? () => _save(context, ref) : null,
      secondaryLabel: single ? editLabel : editManyLabel,
      onSecondary: () => _edit(context),
      children: [
        if (state.saveFailed)
          const AppAlert(
            tone: AppAlertTone.error,
            title: ManualQuizEditorScreen.saveFailedTitle,
            message: ManualQuizEditorScreen.saveFailedMessage,
          ),
        if (single) ...[
          AppInfoRow(
            title: questions.single.prompt.trim(),
            caption: questions.single.type == QuestionType.multipleChoice
                ? choicesOf(questions.single.options)
                : questions.single.type.label,
          ),
          AppInfoRow(title: correctLabel, caption: answerOf(questions.single)),
        ] else
          for (final (i, question) in questions.indexed)
            AppInfoRow(
              title: '${i + 1}. ${question.prompt.trim()}',
              caption: captionOf(question),
            ),
      ],
    );
  }
}
