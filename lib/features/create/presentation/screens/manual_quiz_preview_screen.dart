import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/manual_quiz_controller.dart';
import 'manual_quiz_editor_screen.dart';

/// The preview of a manual quiz (v2 CP2, `/create/manual/preview`), from the
/// editor's "Preview quiz" (CP1).
///
/// A status page: a Sage card ("ONE QUESTION · MULTIPLE CHOICE", the quiz's
/// title, "Review your question before saving.", the pen), the question over
/// its lettered choices ("A. Monitor   B. Printer" / "C. Keyboard   D.
/// Speaker"), the correct answer ("C. Keyboard"), and "Save quiz" (→ "Quiz
/// saved", CP3) over "Edit question" (→ the editor, as it was).
///
/// Opened without a complete question (a link), it says there is nothing to
/// preview yet, with "Edit question". A failed save shows a notice over the
/// rows.
class ManualQuizPreviewScreen extends ConsumerWidget {
  const ManualQuizPreviewScreen({super.key});

  static const title = 'Preview manual quiz';
  static const eyebrow = 'ONE QUESTION · MULTIPLE CHOICE';
  static const body = 'Review your question before saving.';
  static const correctLabel = 'Correct answer';
  static const saveLabel = 'Save quiz';
  static const editLabel = 'Edit question';

  /// Opened with nothing written. Provisional.
  static const emptyTitle = 'Nothing to preview yet';
  static const emptyMessage = 'Write your question in the editor first.';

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

  void _edit(BuildContext context) {
    final router = GoRouter.of(context);
    if (pageUnderIs(router, Routes.manualQuiz)) {
      router.pop();
    } else {
      router.go(Routes.manualQuiz);
    }
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final quiz = await ref.read(manualQuizControllerProvider.notifier).save();
    if (quiz == null || !context.mounted) return;
    context.go(Routes.manualQuizSaved(quiz.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manualQuizControllerProvider);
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
    return StatusScaffold(
      title: title,
      onBack: () => _edit(context),
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: draft.title.trim(),
        body: body,
        icon: AppIcons.penLine,
      ),
      primaryLabel: saveLabel,
      onPrimary: state.canSave ? () => _save(context, ref) : null,
      secondaryLabel: editLabel,
      onSecondary: () => _edit(context),
      children: [
        if (state.saveFailed)
          const AppAlert(
            tone: AppAlertTone.error,
            title: ManualQuizEditorScreen.saveFailedTitle,
            message: ManualQuizEditorScreen.saveFailedMessage,
          ),
        AppInfoRow(
          title: state.question.prompt.trim(),
          caption: choicesOf(state.question.options),
        ),
        AppInfoRow(
          title: correctLabel,
          caption:
              '${letterOf(state.question.correctIndex)}. '
              '${state.question.answer.trim()}',
        ),
      ],
    );
  }
}
