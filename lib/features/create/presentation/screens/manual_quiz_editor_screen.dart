import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/manual_quiz_controller.dart';
import '../widgets/manual_quiz_field_row.dart';

/// The manual quiz editor (v2 CP1, `/create/manual`): the Manual quiz tool of
/// the Create sheet and screen (119–121), designed by v2 (GAP-14).
///
/// A status page: a Sage card ("CREATE WITHOUT AI", "New manual quiz", how
/// it works, the pen over a line), then four fields written in place ("Quiz title",
/// "Question 1 · Multiple choice", "Correct answer", "Other options" split
/// at commas or middle dots), and "Preview quiz" (→ CP2) over "Save draft"
/// pinned at the bottom. One question only, as drawn (INC-48).
///
/// Both buttons wait for a complete question. "Save draft" saves the quiz
/// at once and opens "Quiz saved" (CP3), as the prototype links it (INC-79);
/// a failed save shows a notice over the fields. The fields ride above the
/// keyboard. Back returns to where the editor was opened (121 in the
/// prototype), dropping what was written.
class ManualQuizEditorScreen extends ConsumerStatefulWidget {
  const ManualQuizEditorScreen({super.key});

  static const title = 'Manual quiz editor';
  static const eyebrow = 'CREATE WITHOUT AI';
  static const heading = 'New manual quiz';
  static const body =
      'Write the question, add answer choices, and mark the correct option.';
  static const previewLabel = 'Preview quiz';
  static const saveDraftLabel = 'Save draft';

  static const titleLabel = 'Quiz title';
  static const promptLabel = 'Question 1 · Multiple choice';
  static const correctLabel = 'Correct answer';
  static const othersLabel = 'Other options';

  /// What an empty field says. Provisional: CP1 draws filled fields.
  static const titleHint = 'Name your quiz';
  static const promptHint = 'Write your question';
  static const correctHint = 'The right answer';
  static const othersHint = 'Wrong answers, separated by commas';

  /// The save notice (shared with the preview, CP2).
  static const saveFailedTitle = "Couldn't save your quiz";
  static const saveFailedMessage = 'Check your connection and try again.';

  @override
  ConsumerState<ManualQuizEditorScreen> createState() =>
      _ManualQuizEditorScreenState();
}

class _ManualQuizEditorScreenState
    extends ConsumerState<ManualQuizEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _prompt;
  late final TextEditingController _correct;
  late final TextEditingController _others;

  ManualQuizController get _controller =>
      ref.read(manualQuizControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final state = ref.read(manualQuizControllerProvider);
    _title = TextEditingController(text: state.title);
    _prompt = TextEditingController(text: state.prompt);
    _correct = TextEditingController(text: state.correctAnswer);
    _others = TextEditingController(text: state.otherOptionsText);
  }

  @override
  void dispose() {
    for (final c in [_title, _prompt, _correct, _others]) {
      c.dispose();
    }
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.create);
    }
  }

  void _preview() {
    FocusScope.of(context).unfocus();
    context.push<void>(Routes.manualQuizPreview);
  }

  Future<void> _saveDraft() async {
    FocusScope.of(context).unfocus();
    final quiz = await _controller.save();
    if (quiz == null || !mounted) return;
    context.go(Routes.manualQuizSaved(quiz.id));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(manualQuizControllerProvider);
    final canSave = state.canSave;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: StatusScaffold(
        title: ManualQuizEditorScreen.title,
        onBack: _back,
        card: const AppStatusCard(
          eyebrow: ManualQuizEditorScreen.eyebrow,
          title: ManualQuizEditorScreen.heading,
          body: ManualQuizEditorScreen.body,
          icon: AppIcons.penLine,
        ),
        primaryLabel: ManualQuizEditorScreen.previewLabel,
        onPrimary: canSave ? _preview : null,
        secondaryLabel: ManualQuizEditorScreen.saveDraftLabel,
        onSecondary: canSave ? _saveDraft : null,
        children: [
          if (state.saveFailed)
            const AppAlert(
              tone: AppAlertTone.error,
              title: ManualQuizEditorScreen.saveFailedTitle,
              message: ManualQuizEditorScreen.saveFailedMessage,
            ),
          ManualQuizFieldRow(
            key: const ValueKey('manual-title'),
            label: ManualQuizEditorScreen.titleLabel,
            hint: ManualQuizEditorScreen.titleHint,
            controller: _title,
            onChanged: _controller.setTitle,
            textCapitalization: TextCapitalization.words,
          ),
          ManualQuizFieldRow(
            key: const ValueKey('manual-prompt'),
            label: ManualQuizEditorScreen.promptLabel,
            hint: ManualQuizEditorScreen.promptHint,
            controller: _prompt,
            onChanged: _controller.setPrompt,
          ),
          ManualQuizFieldRow(
            key: const ValueKey('manual-correct'),
            label: ManualQuizEditorScreen.correctLabel,
            hint: ManualQuizEditorScreen.correctHint,
            controller: _correct,
            onChanged: _controller.setCorrectAnswer,
          ),
          ManualQuizFieldRow(
            key: const ValueKey('manual-others'),
            label: ManualQuizEditorScreen.othersLabel,
            hint: ManualQuizEditorScreen.othersHint,
            controller: _others,
            onChanged: _controller.setOtherOptions,
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
    );
  }
}
