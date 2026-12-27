import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import 'question_footer.dart';

/// The sheet a wrong answer opens (frame 129): "Not quite!", the answer given,
/// and a choice between trying again and revealing the answer.
///
/// An [AppSheet] with its grabber. The heading is a 24 Talon-500 lightbulb
/// beside "Not quite!" (S1) over "Every mistake is a chance to learn." (C3
/// Grey-500). "YOUR ANSWER" (C3 Talon-900) and [answer] (B2) sit on a Talon-50
/// tile, radius 16, padding 12; the question under it is C1. The footer has
/// the filled "Try again", the outline "Reveal answer & comments" (grey, as
/// the other secondary buttons of sheets), 12 apart, then the "Don't ask again
/// for this quiz" checkbox and its caption, 16 below.
///
/// Both buttons hand over the checkbox: [onTryAgain] and [onReveal] get true
/// when "Don't ask again" is ticked. While [busy] (saving the reveal) both
/// wait; [failed] adds an error notice above them, and the same buttons try
/// again.
///
/// The design draws the checkbox grey (a Grey-300 box, Grey-400 label), not as
/// the DS default (Sage-500), so it is drawn here; ticked it is the DS
/// Selected look (Sage-500, white check).
class WrongAnswerSheet extends StatefulWidget {
  const WrongAnswerSheet({
    super.key,
    required this.answer,
    required this.onTryAgain,
    required this.onReveal,
    this.busy = false,
    this.failed = false,
  });

  /// What the student answered, under "YOUR ANSWER".
  final String answer;
  final ValueChanged<bool> onTryAgain;
  final ValueChanged<bool> onReveal;

  /// Both buttons are disabled while an answer is being saved.
  final bool busy;
  final bool failed;

  static const title = 'Not quite!';
  static const subtitle = 'Every mistake is a chance to learn.';
  static const answerLabel = 'YOUR ANSWER';
  static const prompt =
      'Would you like another try, or see the correct answer and explanation?';
  static const tryAgainLabel = 'Try again';
  static const revealLabel = 'Reveal answer & comments';
  static const failedTitle = "Couldn't reveal the answer";
  static const dontAskLabel = "Don't ask again for this quiz";
  static const dontAskNote =
      'Revealed answers are still saved to your Mistake Bank.';

  /// Heading icon size, and the gap between it and the text (spec 129: 24, 10).
  static const iconSize = 24.0;
  static const iconGap = 10.0;

  /// Padding inside the answer tile, and the gap between the parts of the
  /// sheet's content and between the two buttons (spec 129: 12).
  static const tilePadding = AppSpacing.sm;
  static const gap = AppSpacing.sm;

  /// Gap between the buttons and the checkbox block (spec 129: 16).
  static const footerGap = AppSpacing.md;

  @override
  State<WrongAnswerSheet> createState() => _WrongAnswerSheetState();
}

class _WrongAnswerSheetState extends State<WrongAnswerSheet> {
  bool _dontAsk = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final busy = widget.busy;
    return AppSheet(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.failed) ...[
            const AppAlert(
              title: WrongAnswerSheet.failedTitle,
              message: QuestionFooter.failureMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
            const SizedBox(height: WrongAnswerSheet.gap),
          ],
          AppButton(
            label: WrongAnswerSheet.tryAgainLabel,
            expand: true,
            onPressed: busy ? null : () => widget.onTryAgain(_dontAsk),
          ),
          const SizedBox(height: WrongAnswerSheet.gap),
          AppButton(
            label: WrongAnswerSheet.revealLabel,
            expand: true,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            onPressed: busy ? null : () => widget.onReveal(_dontAsk),
          ),
          const SizedBox(height: WrongAnswerSheet.footerGap),
          _DontAskAgain(
            value: _dontAsk,
            onChanged: (value) => setState(() => _dontAsk = value),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.lightbulb,
                size: WrongAnswerSheet.iconSize,
                color: colors.iconWarning,
              ),
              const SizedBox(width: WrongAnswerSheet.iconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        WrongAnswerSheet.title,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      WrongAnswerSheet.subtitle,
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: WrongAnswerSheet.gap),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.talon50,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(WrongAnswerSheet.tilePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    WrongAnswerSheet.answerLabel,
                    style: AppTypography.c3.copyWith(color: AppColors.talon900),
                  ),
                  Text(
                    widget.answer,
                    style: AppTypography.b2.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: WrongAnswerSheet.gap),
          Text(
            WrongAnswerSheet.prompt,
            style: AppTypography.c1.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// "Don't ask again for this quiz" and its caption (spec 129, "Frame 1286"): a
/// 24 box (radius 8, a 1.5 Grey-300 outline) with the B3 label in Grey-400 8
/// after it, and the C1 caption 8 below, also Grey-400. Ticked, the box is
/// Sage-500 with a white check (the DS Selected look).
class _DontAskAgain extends StatelessWidget {
  const _DontAskAgain({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  static const boxSize = 24.0;
  static const boxBorder = 1.5;
  static const checkSize = 20.0;
  static const gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          checked: value,
          label: WrongAnswerSheet.dontAskLabel,
          onTap: () => onChanged(!value),
          excludeSemantics: true,
          child: GestureDetector(
            key: const ValueKey('dont-ask-again'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!value),
            child: Row(
              children: [
                Container(
                  key: const ValueKey('dont-ask-again-box'),
                  width: boxSize,
                  height: boxSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value ? AppColors.sage500 : null,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadii.xs),
                    ),
                    border: Border.all(
                      color: value ? AppColors.sage500 : AppColors.grey300,
                      width: boxBorder,
                    ),
                  ),
                  child: value
                      ? const Icon(
                          AppIcons.check,
                          size: checkSize,
                          color: AppColors.onFill,
                        )
                      : null,
                ),
                const SizedBox(width: gap),
                Flexible(
                  child: Text(
                    WrongAnswerSheet.dontAskLabel,
                    style: AppTypography.b3.copyWith(color: colors.textGrey),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: gap),
        Text(
          WrongAnswerSheet.dontAskNote,
          style: AppTypography.c1.copyWith(color: colors.textGrey),
        ),
      ],
    );
  }
}
