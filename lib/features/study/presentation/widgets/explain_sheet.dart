import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/reader.dart';
import '../../../../data/providers.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/explain_controller.dart';

/// Opens "Explain simply" (frame 91) for [text], the sentence picked in the
/// reader of [materialId], and asks for [action] at once (Explain, or Example
/// for "Give an example"). The scrim is the design's 10 % black.
Future<void> showExplainSheet(
  BuildContext context, {
  required String materialId,
  required String text,
  ExplainAction action = ExplainAction.explain,
}) {
  return showAppSheet<void>(
    context,
    barrierColor: AppColors.black10,
    builder: (_) =>
        ExplainSheet(materialId: materialId, text: text, action: action),
  );
}

/// "Explain simply" (frame 91): the AI's plain-words take on a sentence of
/// the reviewer, with the language chips English / Tagalog / Taglish, "Give
/// an example", "Even simpler", "Save to notes" and the talon cost.
///
/// Each answer costs a talon ([ExplainController]); the caption says so with
/// the balance left ("Uses 1 talon credit · 23 left"). While an answer loads
/// the buttons and chips wait and the last answer stays (a loader before the
/// first). A failed request (too few talons, a network error) shows a notice
/// with "Try again". Changing the language asks again in that language.
/// "Give an example" closes the sheet and opens the reviewer's worked example
/// (CS11, INC-77). "Save to notes" keeps the answer with its sentence in
/// the reviewer's notes and opens them in place of the sheet (GAP-30); a
/// failed save shows an alert over the button.
///
/// Sizes (spec 91): the AppSheet frame (grabber, 28 side inset for the
/// content, 24 for the buttons); the title row (sparkles 16, 10, B2), the
/// answer (C1) and the Sky-50 source pill (C3 Sky-700, radius 16, 4/8 inside)
/// 12 apart over a Grey-200 line 16 below; the chips 16 apart; the two
/// outline buttons 8 apart, 12 above "Save to notes", the C1 caption 8 below.
class ExplainSheet extends ConsumerStatefulWidget {
  const ExplainSheet({
    super.key,
    required this.materialId,
    required this.text,
    this.action = ExplainAction.explain,
  });

  final String materialId;
  final String text;

  /// What to ask for first.
  final ExplainAction action;

  static const title = 'Explain simply';
  static const saveLabel = 'Save to notes';
  static const saveKey = Key('explain-save');
  static const saveFailed = "The note wasn't saved. Try again.";

  /// The talon cost the caption shows before the first answer: the price
  /// of one answer (`Explanation.talonCost` once one came back).
  static const defaultCost = 1;

  /// Space between the parts of the content and between the button rows.
  static const gap = AppSpacing.sm;

  /// Space between the sparkles icon and the title.
  static const titleGap = 10.0;

  /// Size of the sparkles icon.
  static const iconSize = 16.0;

  /// "Uses 1 talon credit · 23 left".
  static String costLabel(int cost, int? left) {
    final uses = 'Uses ${countNoun(cost, 'talon credit')}';
    return left == null ? uses : '$uses · $left left';
  }

  @override
  ConsumerState<ExplainSheet> createState() => _ExplainSheetState();
}

class _ExplainSheetState extends ConsumerState<ExplainSheet> {
  late final ExplainRequest _request = (
    materialId: widget.materialId,
    text: widget.text,
  );

  ExplainController get _controller =>
      ref.read(explainControllerProvider(_request).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.ask(action: widget.action);
    });
  }

  /// "Give an example" opens the reviewer's worked example (CS11) in place of
  /// the sheet.
  void _openExample() {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    unawaited(router.push(Routes.readerExample(widget.materialId)));
  }

  bool _saving = false;
  bool _saveFailed = false;

  /// Keeps the answer in the reviewer's notes, then opens them in place of
  /// the sheet; a failed save says so in the sheet.
  Future<void> _saveToNotes(Explanation answer) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    final router = GoRouter.of(context);
    try {
      await ref
          .read(readerRepositoryProvider)
          .saveNote(
            SavedNote(
              materialId: widget.materialId,
              sentence: widget.text,
              text: answer.text,
              language: answer.language,
              savedAt: ref.read(clockProvider)(),
            ),
          );
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    unawaited(router.push(Routes.readerNotes(widget.materialId)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = ref.watch(explainControllerProvider(_request));
    final left = ref.watch(walletProvider).value?.talons;
    final busy = state.loading;
    return AppSheet(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Give an example',
                  style: AppButtonStyle.outline,
                  tone: AppButtonTone.neutral,
                  expand: true,
                  onPressed: busy ? null : _openExample,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: AppButton(
                  label: 'Even simpler',
                  style: AppButtonStyle.outline,
                  tone: AppButtonTone.neutral,
                  expand: true,
                  onPressed: busy ? null : () => _controller.ask(simpler: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: ExplainSheet.gap),
          if (_saveFailed) ...[
            AppAlert(
              title: ExplainSheet.saveFailed,
              tone: AppAlertTone.error,
              onClose: () => setState(() => _saveFailed = false),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          AppButton(
            key: ExplainSheet.saveKey,
            label: ExplainSheet.saveLabel,
            expand: true,
            onPressed: switch (state.answer) {
              final answer? when !busy && !_saving => () => _saveToNotes(
                answer,
              ),
              _ => null,
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            ExplainSheet.costLabel(
              state.answer?.talonCost ?? ExplainSheet.defaultCost,
              left,
            ),
            textAlign: TextAlign.center,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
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
                AppIcons.sparkles,
                size: ExplainSheet.iconSize,
                color: colors.iconSecondaryAccent,
              ),
              const SizedBox(width: ExplainSheet.titleGap),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    ExplainSheet.title,
                    style: AppTypography.b2.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: ExplainSheet.gap),
          _Answer(state: state, onRetry: () => _controller.ask()),
          const SizedBox(height: ExplainSheet.gap),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final language in ExplainLanguage.values)
                AppChip.choice(
                  label: language.label,
                  style: AppChipStyle.neutral,
                  selected: state.language == language,
                  // Stays enabled (a disabled chip greys out); the
                  // controller ignores taps while an answer loads.
                  onSelected: (_) {
                    if (state.language != language) {
                      _controller.ask(language: language);
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The answer and its source pill over a Grey-200 line, a loader before the
/// first answer, or the failure notice.
class _Answer extends StatelessWidget {
  const _Answer({required this.state, required this.onRetry});

  final ExplainSheetState state;
  final VoidCallback onRetry;

  /// Space under the answer, above its line.
  static const bottomPadding = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answer = state.answer;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.grey200)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: bottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.failed) ...[
              AppAlert(
                title: 'Could not explain this',
                message:
                    'You may not have enough talons, or the connection '
                    'dropped. Please try again.',
                tone: AppAlertTone.error,
                icon: AppIcons.circleX,
                actionLabel: 'Try again',
                onAction: onRetry,
              ),
              if (answer != null) const SizedBox(height: ExplainSheet.gap),
            ],
            if (answer == null && !state.failed)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Center(child: AppLoader()),
              ),
            if (answer != null) ...[
              AnimatedOpacity(
                opacity: state.loading ? 0.5 : 1,
                duration: const Duration(milliseconds: 150),
                child: Text(
                  answer.text,
                  style: AppTypography.c1.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: ExplainSheet.gap),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.sky50,
                  borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xxs,
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    answer.sourceLabel,
                    style: AppTypography.c3.copyWith(color: AppColors.sky700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
