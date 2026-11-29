import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/step_scaffold.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../core/widgets/selection/app_toggle.dart';
import '../../../../data/models/create.dart';
import '../../application/quiz_draft_controller.dart';
import '../widgets/quiz_option_card.dart';
import 'quiz_source_screen.dart';

/// Create quiz, step 2 of 3 (frame 115): the title, the number of questions,
/// the difficulty, the question types and two preferences.
///
/// The title starts as the source's ("Week 1: Computer Basics Quiz") and
/// follows it until the student edits it; a blank one falls back to it. At
/// least one question type stays chosen. Continue always works: everything
/// has a default. The choices live in [quizDraftProvider], so going back and
/// forth keeps them.
class QuizCustomizeScreen extends ConsumerStatefulWidget {
  const QuizCustomizeScreen({super.key});

  /// Longest title, so it still fits the preview (116) and the lists.
  static const maxTitleLength = 80;

  @override
  ConsumerState<QuizCustomizeScreen> createState() =>
      _QuizCustomizeScreenState();
}

class _QuizCustomizeScreenState extends ConsumerState<QuizCustomizeScreen> {
  final _title = TextEditingController();
  final _titleFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(_syncTitle);
    ref
      ..listenManual(quizDraftProvider, (_, _) => _syncTitle())
      ..listenManual(
        quizSourcesProvider,
        (_, _) => _syncTitle(),
        fireImmediately: true,
      );
  }

  @override
  void dispose() {
    _titleFocus
      ..removeListener(_syncTitle)
      ..dispose();
    _title.dispose();
    super.dispose();
  }

  /// Shows the draft's title, unless the student is typing one.
  void _syncTitle() {
    if (_titleFocus.hasFocus) return;
    final draft = ref.read(quizDraftProvider);
    final sources = ref.read(quizSourcesProvider).value ?? const [];
    final title = draft.titleFor(draft.sourceIn(sources));
    if (_title.text != title) _title.text = title;
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(quizDraftProvider).setup;
    final controller = ref.read(quizDraftProvider.notifier);
    return StepScaffold(
      look: StepScaffoldLook.wizard,
      ctaLayout: StepCtaLayout.inline,
      title: 'Create quiz',
      step: 2,
      totalSteps: QuizSourceScreen.steps,
      heading: 'Customize your quiz',
      subheading: 'Set up your practice questions.',
      onBack: () => Navigator.maybePop(context),
      primaryLabel: 'Continue',
      onPrimary: () {
        FocusScope.of(context).unfocus();
        context.push(Routes.quizPreview);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section(
            label: 'Quiz title:',
            child: AppTextField(
              controller: _title,
              focusNode: _titleFocus,
              placeholder: 'Quiz title',
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                LengthLimitingTextInputFormatter(
                  QuizCustomizeScreen.maxTitleLength,
                ),
              ],
              onChanged: controller.setTitle,
            ),
          ),
          _Section(
            label: 'Number of questions',
            child: _ChipRow<int>(
              values: QuizSetup.questionCountChoices,
              label: (v) => '$v',
              selected: setup.questionCount,
              onSelected: controller.setQuestionCount,
            ),
          ),
          _Section(
            label: 'Difficulty',
            child: _ChipRow<Difficulty>(
              values: Difficulty.values,
              label: (v) => v.label,
              selected: setup.difficulty,
              onSelected: controller.setDifficulty,
            ),
          ),
          _Section(
            label: 'Question types',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final type in QuestionType.values) ...[
                  if (type != QuestionType.values.first)
                    const SizedBox(height: AppSpacing.md),
                  QuizOptionCard(
                    key: ValueKey('quiz-type-${type.name}'),
                    kind: QuizOptionKind.checkbox,
                    label: type.label,
                    selected: setup.questionTypes.contains(type),
                    onTap: () => controller.toggleType(type),
                  ),
                ],
              ],
            ),
          ),
          _Section(
            label: 'Quiz preferences',
            last: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Preference(
                  title: 'Show explanations',
                  caption: 'Review answers after submitting',
                  value: setup.showExplanations,
                  onChanged: controller.setShowExplanations,
                ),
                const SizedBox(height: AppSpacing.md),
                _Preference(
                  title: 'Shuffle questions',
                  caption: 'Change the question order each attempt',
                  value: setup.shuffle,
                  onChanged: controller.setShuffle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A part of step 2: a B2 label and, 16 below, its control, with 8 above and
/// below (spec 115, "Frame 1198"); the parts are 16 apart.
class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child, this.last = false});

  final String label;
  final Widget child;

  /// The last part has no gap under it.
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs + (last ? 0 : AppSpacing.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              label,
              style: AppTypography.b2.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Choice chips that share the width, 16 apart (spec 115, "Frame 22").
class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.values,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final List<T> values;
  final String Function(T value) label;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, value) in values.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.md),
          Expanded(
            child: AppChip.choice(
              label: label(value),
              style: AppChipStyle.neutral,
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
          ),
        ],
      ],
    );
  }
}

/// A preference: its title (C2) over a caption (C3 Grey-500), 4 apart, and a
/// toggle 16 from them (spec 115, "Frame 1155").
class _Preference extends StatelessWidget {
  const _Preference({
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.c2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  caption,
                  style: AppTypography.c3.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          AppToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
