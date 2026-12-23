import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/selection/app_radio.dart';
import '../../../../data/models/leaderboard.dart';
import '../../application/results_controller.dart';
import 'results_leaderboard_row.dart';

/// Opens the ranking-privacy sheet (frame 133) over the results of the quiz
/// [quizId] and completes when it is gone. [entry] is the current user's row
/// of the leaderboard, which the preview shows under each choice.
///
/// The sheet closes like any other (scrim, drag, back key), without saving;
/// "Save preference" closes it once the choice is stored, and the leaderboard's
/// rows are fetched again behind it. While the choice is being saved the scrim
/// and the back key wait; a drag that closes it anyway does not stop the save,
/// which finishes behind it ([RankingPrivacyController]).
Future<void> showRankingPrivacySheet(
  BuildContext context, {
  required String quizId,
  required LeaderboardEntry entry,
}) {
  return showAppSheet<void>(
    context,
    builder: (_) => _RankingPrivacyHost(quizId: quizId, entry: entry),
  );
}

/// "How should you appear in rankings?" (frame 133): the three ways to appear
/// on a leaderboard as radios, a preview of the user's own row under the
/// chosen one, a note, and "Save preference".
///
/// An [AppSheet] with its grabber. The heading is the title (S1) over "Choose
/// what other students see on leaderboards." (C3 Grey-500). Each option is a
/// radio (24) 16 before a label (B1) over what it shows (C3 Grey-500): the
/// display name ([username]), the nickname ([nickname]) or "Hide your identity
/// on public rankings". The options are 12 apart and the whole row, with 6
/// above and below, is the tap target. A Grey-200 line (1) closes the block.
///
/// The preview is the user's [entry] as the leaderboard would show it under
/// the chosen option: Grey-50, radius 16, padding 12, under "LEADERBOARD
/// PREVIEW" (C3), with the rank circle muted and the identity tag of the
/// option (none for the display name). The design draws the nickname only;
/// the display name shows the username without a tag, and an anonymous user
/// the mask and an alias, [anonymousName] (GAP-39). The note under it is C1
/// Grey-500.
///
/// [onSave] runs on the button. While [busy] (the choice is being saved) the
/// button waits and the options take no taps; [failed] adds an error notice
/// above the button, and the same button tries again.
class RankingPrivacySheet extends StatelessWidget {
  const RankingPrivacySheet({
    super.key,
    required this.username,
    required this.nickname,
    required this.selected,
    required this.entry,
    required this.onSelected,
    required this.onSave,
    this.busy = false,
    this.failed = false,
  });

  /// The display name, and the nickname, as the profile has them.
  final String username;
  final String nickname;

  /// The option chosen.
  final RankingVisibility selected;

  /// The user's row of the leaderboard, for the preview.
  final LeaderboardEntry entry;

  final ValueChanged<RankingVisibility> onSelected;
  final VoidCallback onSave;
  final bool busy;
  final bool failed;

  static const title = 'How should you appear in rankings?';
  static const subtitle = 'Choose what other students see on leaderboards.';
  static const anonymousCaption = 'Hide your identity on public rankings';
  static const previewLabel = 'LEADERBOARD PREVIEW';
  static const note =
      'This controls how your identity is displayed, not whether your score '
      'is included. A separate participation setting is needed to opt out of '
      'public rankings entirely.';
  static const saveLabel = 'Save preference';

  /// The notice after a failed save (provisional, GAP-21).
  static const failedTitle = "Couldn't save your preference";
  static const failedMessage = 'Please check your connection and try again.';

  /// The name an anonymous user shows in the preview. The design has no alias
  /// for the user (the sample has "Anonymous Hoot" for someone else), so this
  /// one is provisional (GAP-39).
  static const anonymousName = 'Anonymous Owl';

  /// Space between the parts of the sheet's content (spec "Frame 1245": gap
  /// 12) and between the options (spec "Frame 1297": gap 12).
  static const gap = AppSpacing.sm;

  /// Space above and below an option, so two are [gap] apart and the row is
  /// 50 tall, a tap target.
  static const optionInset = AppSpacing.sm / 2;

  /// Space between a radio and its text (spec "Radio + Text": gap 16).
  static const optionGap = AppSpacing.md;

  /// Padding of the preview card (spec "Frame 1173": 12).
  static const previewPadding = AppSpacing.sm;

  /// What the option [visibility] says under its name.
  String captionOf(RankingVisibility visibility) => switch (visibility) {
    RankingVisibility.displayName => username,
    RankingVisibility.nickname => nickname,
    RankingVisibility.anonymous => anonymousCaption,
  };

  /// The user's row as the preview shows it under the option [visibility].
  LeaderboardEntry previewEntry(RankingVisibility visibility) => entry.copyWith(
    name: switch (visibility) {
      RankingVisibility.displayName => username,
      RankingVisibility.nickname => nickname,
      RankingVisibility.anonymous => anonymousName,
    },
    visibility: visibility,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppSheet(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failed) ...[
            const AppAlert(
              title: failedTitle,
              message: failedMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
            const SizedBox(height: gap),
          ],
          AppButton(
            label: saveLabel,
            expand: true,
            onPressed: busy ? null : onSave,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A Container: it lays the line out under the padding, as the
          // design has it (spec "Frame 1297": 192 and 12, then the line).
          Container(
            padding: const EdgeInsets.only(bottom: gap - optionInset),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.grey200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.s1.copyWith(color: colors.textPrimary),
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.c3.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: gap - optionInset),
                IgnorePointer(
                  ignoring: busy,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final visibility in RankingVisibility.values)
                        _Option(
                          key: ValueKey('ranking-option-${visibility.name}'),
                          visibility: visibility,
                          caption: captionOf(visibility),
                          selected: visibility == selected,
                          onSelected: onSelected,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: gap),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(previewPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    previewLabel,
                    style: AppTypography.c3.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: gap),
                  ResultsLeaderboardRow(
                    key: const ValueKey('ranking-preview'),
                    entry: previewEntry(selected),
                    preview: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: gap),
          Text(
            note,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// One way to appear: a radio, its name (B1) and what it shows (C3 Grey-500).
/// The whole row chooses it, and a screen reader hears one radio button.
class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.visibility,
    required this.caption,
    required this.selected,
    required this.onSelected,
  });

  final RankingVisibility visibility;
  final String caption;
  final bool selected;
  final ValueChanged<RankingVisibility> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '${visibility.label}, $caption',
      onTap: () => onSelected(visibility),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(visibility),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: RankingPrivacySheet.optionInset,
          ),
          child: Row(
            children: [
              AppRadio<RankingVisibility>(
                value: visibility,
                groupValue: selected ? visibility : null,
                onChanged: onSelected,
              ),
              const SizedBox(width: RankingPrivacySheet.optionGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visibility.label,
                      style: AppTypography.b1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      caption,
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Closes the sheet this [context] belongs to, once. A sheet already on its
/// way out is not the current route any more, and a second pop would take the
/// screen under it.
void _closeSheet(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route != null && route.isCurrent) Navigator.pop(context);
}

/// Wires [RankingPrivacySheet] to [RankingPrivacyController]: the load, the
/// picks and the save, which closes the sheet once it went through. A loader
/// and an error state with its retry stand in for the sheet while the profile
/// loads and when it fails. The back key does nothing while the choice is
/// being saved.
class _RankingPrivacyHost extends ConsumerWidget {
  const _RankingPrivacyHost({required this.quizId, required this.entry});

  final String quizId;
  final LeaderboardEntry entry;

  Future<void> _save(
    BuildContext context,
    RankingPrivacyController controller,
  ) async {
    final saved = await controller.save();
    if (saved && context.mounted) _closeSheet(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = rankingPrivacyControllerProvider(quizId);
    final controller = ref.read(provider.notifier);
    final state = ref.watch(provider);
    if (state.value case final data?) {
      return PopScope(
        canPop: !data.saving,
        child: RankingPrivacySheet(
          username: data.username,
          nickname: data.nickname,
          selected: data.selected,
          entry: entry,
          busy: data.saving,
          failed: data.saveFailed,
          onSelected: controller.select,
          onSave: () => unawaited(_save(context, controller)),
        ),
      );
    }
    if (state.hasError && !state.isLoading) {
      return AppSheet(child: ErrorState(onRetry: controller.reload));
    }
    return const AppSheet(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      ),
    );
  }
}
