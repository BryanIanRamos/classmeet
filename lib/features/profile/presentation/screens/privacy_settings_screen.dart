import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/selection/selectable_card.dart';
import '../../../../data/models/leaderboard.dart';
import '../../application/privacy_controller.dart';
import '../widgets/settings_page.dart';

/// Settings → Privacy and data (GAP-74, `/profile/settings/privacy`, no
/// frame; PP4's line "Download or delete my data (RA 10173)").
///
/// How the student shows on rankings (the choices of the ranking sheet,
/// 133; each saves at once), when they consented (AP4) with links to the
/// Terms of Use and the Privacy Policy, "Download a copy" (sent to their
/// email) and "Delete my account", which asks them to type DELETE first,
/// then signs out. Until the backend (D-18) the copy and the deletion are
/// only recorded by the fakes.
class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  static const title = 'Privacy and data';
  static const rankingsTitle = 'Rankings';
  static const rankingsLine = 'How your name shows on leaderboards.';
  static const anonymousCaption = 'Hide your identity on public rankings';
  static const consentTitle = 'Your consent';
  static const termsLabel = 'Terms of Use';
  static const privacyLabel = 'Privacy Policy';
  static const dataTitle = 'Your data';
  static const dataLine =
      'The Data Privacy Act (RA 10173) lets you get a copy of your data '
      'or have it deleted.';
  static const copyLabel = 'Download a copy';
  static const deleteLabel = 'Delete my account';

  static const copyKey = Key('privacy-copy');
  static const deleteKey = Key('privacy-delete');
  static Key visibilityKeyOf(RankingVisibility v) => ValueKey('ranking-$v');

  /// "You agreed … on Dec 1, 2026." or, without a date, at sign-up.
  static String consentOf(DateTime? at) =>
      'You agreed to the Terms of Use and to ClassMeet processing your '
      'study data ${at == null ? 'when you signed up' : 'on ${monthDay(at)}, ${at.year}'}.';

  /// "We'll email a copy to … within 3 days."
  static String copySentOf(String email) =>
      "We'll email a copy of your data to $email within 3 days.";

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.read(privacyProvider.notifier);
    return SettingsPage<PrivacyState>(
      title: title,
      view: ref.watch(privacyProvider),
      onRetry: () => ref.invalidate(privacyProvider),
      content: (state) {
        final colors = context.colors;
        final failure = state.failure;
        String captionOf(RankingVisibility v) => switch (v) {
          RankingVisibility.displayName => state.user.username,
          RankingVisibility.nickname => state.user.nickname,
          RankingVisibility.anonymous => anonymousCaption,
        };
        return [
          const SettingsGroupTitle(title: rankingsTitle, line: rankingsLine),
          for (final v in RankingVisibility.values) ...[
            SelectableCard(
              key: visibilityKeyOf(v),
              title: v.label,
              description: captionOf(v),
              selected: state.visibility == v,
              indicator: SelectableCardIndicator.radio,
              onTap: () => editor.setVisibility(v),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          const SizedBox(height: AppSpacing.md),
          const SettingsGroupTitle(title: consentTitle),
          Text(
            consentOf(state.consentedAt),
            style: AppTypography.b4.copyWith(color: colors.textSecondary),
          ),
          Wrap(
            children: [
              AppButton(
                label: termsLabel,
                style: AppButtonStyle.clear,
                size: AppButtonSize.small,
                onPressed: () => unawaited(context.push<void>(Routes.terms)),
              ),
              AppButton(
                label: privacyLabel,
                style: AppButtonStyle.clear,
                size: AppButtonSize.small,
                onPressed: () => unawaited(context.push<void>(Routes.privacy)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const SettingsGroupTitle(title: dataTitle, line: dataLine),
          AppButton(
            key: copyKey,
            label: copyLabel,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            expand: true,
            onPressed: state.busy || state.copyRequested
                ? null
                : editor.requestCopy,
          ),
          if (state.copyRequested) ...[
            const SizedBox(height: AppSpacing.xs),
            AppAlert(
              title: copySentOf(state.user.email),
              tone: AppAlertTone.success,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            key: deleteKey,
            label: deleteLabel,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            expand: true,
            onPressed: state.busy
                ? null
                : () async {
                    final sure = await showDeleteAccountSheet(context);
                    if (sure == true) await editor.deleteAccount();
                  },
          ),
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppAlert(
              title: failure,
              tone: AppAlertTone.error,
              onClose: editor.dismissFailure,
            ),
          ],
        ];
      },
    );
  }
}

/// Asks the student to type DELETE; true when they confirmed.
Future<bool?> showDeleteAccountSheet(BuildContext context) =>
    showAppSheet<bool>(context, builder: (_) => const DeleteAccountSheet());

/// "Delete your account?" (no frame): what goes, a field that takes
/// DELETE, and "Delete account", on only once the word is typed.
class DeleteAccountSheet extends StatefulWidget {
  const DeleteAccountSheet({super.key});

  static const title = 'Delete your account?';
  static const body =
      'Your profile, reviewers, quizzes, streaks and owl are removed for '
      "good. Shared materials stay with the classmates who saved them. This can't be undone.";
  static const word = 'DELETE';
  static const fieldLabel = 'Type DELETE to confirm';
  static const confirmLabel = 'Delete account';
  static const fieldKey = Key('delete-account-field');
  static const confirmKey = Key('delete-account-confirm');

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final _word = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typed = _word.text.trim() == DeleteAccountSheet.word;
    return AppSheet(
      title: DeleteAccountSheet.title,
      onClose: () => Navigator.pop(context, false),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              DeleteAccountSheet.body,
              style: AppTypography.b4.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: DeleteAccountSheet.fieldKey,
              controller: _word,
              label: DeleteAccountSheet.fieldLabel,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                LengthLimitingTextInputFormatter(
                  DeleteAccountSheet.word.length,
                ),
              ],
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: DeleteAccountSheet.confirmKey,
              label: DeleteAccountSheet.confirmLabel,
              expand: true,
              onPressed: typed ? () => Navigator.pop(context, true) : null,
            ),
          ],
        ),
      ),
    );
  }
}
