import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../data/models/create.dart';

/// Where one step of making a quiz stands.
enum QuizStepStatus { waiting, active, done }

/// The four steps of making a quiz (frame 117, "Frame 1264"): a numbered
/// circle per step, joined by a line, with the step's title (B3) and caption
/// (C3). The step being worked on has a loader in its circle, a Sage-50 band
/// fading in from the left and an "In progress" badge.
///
/// Each row is 48 tall and starts 56 under the one before it; the 5 wide line
/// fills the 16 between two 40 circles (Sage-100 after a step that started,
/// Grey-100 before). The design shows the first step only; a finished step
/// (a Sage-100 circle with a check) is provisional.
class QuizGenerationSteps extends StatelessWidget {
  const QuizGenerationSteps({
    super.key,
    required this.stage,
    required this.materialTitle,
  });

  /// The step being worked on; [GenerationStage.done] finishes them all.
  final GenerationStage stage;

  /// "Reviewing Week 2: Number Systems".
  final String materialTitle;

  static const steps = [
    GenerationStage.reading,
    GenerationStage.creating,
    GenerationStage.checking,
    GenerationStage.saving,
  ];

  /// Space between two rows (56 apart, 48 tall).
  static const rowGap = AppSpacing.xs;

  /// Diameter of a circle, and the line between two.
  static const circleSize = 40.0;
  static const lineWidth = 5.0;

  /// Space between a circle and its text (spec 117: gap 8).
  static const textGap = AppSpacing.xs;

  /// A row's inner space (spec 117: pad 4/8).
  static const rowPadding = EdgeInsets.symmetric(
    vertical: AppSpacing.xxs,
    horizontal: AppSpacing.xs,
  );

  /// Height of the line: from one circle's bottom to the next one's top.
  static const _lineHeight = rowGap + 2 * AppSpacing.xxs;

  QuizStepStatus statusOf(GenerationStage step) {
    if (stage.index > step.index) return QuizStepStatus.done;
    return stage == step ? QuizStepStatus.active : QuizStepStatus.waiting;
  }

  String _caption(GenerationStage step) => step == GenerationStage.reading
      ? 'Reviewing $materialTitle'
      : step.caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, step) in steps.indexed) ...[
          if (index > 0)
            SizedBox(
              height: rowGap,
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minHeight: _lineHeight,
                maxHeight: _lineHeight,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: rowPadding.left + (circleSize - lineWidth) / 2,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: lineWidth,
                      height: _lineHeight,
                      child: ColoredBox(
                        color:
                            statusOf(steps[index - 1]) == QuizStepStatus.waiting
                            ? AppColors.grey100
                            : AppColors.sage100,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          _StepRow(
            number: index + 1,
            title: step.title,
            caption: _caption(step),
            status: statusOf(step),
          ),
        ],
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.caption,
    required this.status,
  });

  final int number;
  final String title;
  final String caption;
  final QuizStepStatus status;

  /// Where the active row's band is Sage-50 (spec 117: the gradient's last
  /// stop is at 0.322).
  static const _bandFull = 0.322;

  /// The check in a finished step's circle.
  static const _checkSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = status == QuizStepStatus.active;
    return Semantics(
      container: true,
      label: switch (status) {
        QuizStepStatus.waiting => '$title, waiting',
        QuizStepStatus.active => '$title, in progress',
        QuizStepStatus.done => '$title, done',
      },
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: active
            ? BoxDecoration(
                gradient: AppGradients.fade(
                  AppColors.sage50,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  full: _bandFull,
                ),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadii.lg),
                ),
              )
            : const BoxDecoration(),
        child: Padding(
          padding: QuizGenerationSteps.rowPadding,
          child: Row(
            children: [
              SizedBox.square(
                dimension: QuizGenerationSteps.circleSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: status == QuizStepStatus.waiting
                        ? AppColors.grey100
                        : AppColors.sage100,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: switch (status) {
                      QuizStepStatus.waiting => Text(
                        '$number',
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      QuizStepStatus.active => const AppLoader(
                        size: AppLoaderSize.tiny,
                      ),
                      QuizStepStatus.done => Icon(
                        AppIcons.check,
                        size: _checkSize,
                        color: colors.iconSecondaryAccent,
                      ),
                    },
                  ),
                ),
              ),
              const SizedBox(width: QuizGenerationSteps.textGap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.b3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (active) ...[
                const SizedBox(width: QuizGenerationSteps.textGap),
                const AppBadge(label: 'In progress'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
