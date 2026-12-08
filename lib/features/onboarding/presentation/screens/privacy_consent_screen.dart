import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/selection/app_checkbox.dart';
import '../../application/onboarding_controller.dart';

/// Privacy consent (AP4): the last onboarding step, after the study routine
/// (99), before Home.
///
/// A Sage art panel (AP4 draws an image placeholder: a shield glyph stands
/// in, INC-73), "Your data, your control" and what the data is for, then a
/// card of three checkboxes: the Terms of Use and the processing of study
/// data under RA 10173 (both required, so "Agree and continue" waits for
/// them; neither starts ticked) and "Send me study reminders" (optional: only
/// then does the app ask to notify and schedule the routine's reminders,
/// INC-45). "Agree and continue" records the consent, finishes onboarding
/// and goes Home with `go`; "Read the full privacy policy" opens the policy
/// page (not written yet, GAP-04). A failed save shows an error alert.
class PrivacyConsentScreen extends ConsumerStatefulWidget {
  const PrivacyConsentScreen({super.key});

  static const title = 'Your data, your control';
  static const body =
      'We use your study activity only to personalize reviews and track '
      'progress. You can download or delete your data anytime.';
  static const termsLabel = 'I agree to the Terms of Use';
  static const dataLabel =
      'I consent to processing of my study data (RA 10173)';
  static const remindersLabel = 'Send me study reminders';
  static const agreeLabel = 'Agree and continue';
  static const policyLabel = 'Read the full privacy policy';
  static const failureTitle = 'Could not save your answers';

  /// Height of the art panel (AP4 376 × 180) and its glyph.
  static const artHeight = 180.0;
  static const artIconSize = 28.0;

  /// Gap between the checkbox rows (AP4 14).
  static const rowGap = 14.0;

  @override
  ConsumerState<PrivacyConsentScreen> createState() =>
      _PrivacyConsentScreenState();
}

class _PrivacyConsentScreenState extends ConsumerState<PrivacyConsentScreen> {
  bool _terms = false;
  bool _data = false;
  bool _reminders = false;
  bool _saving = false;
  bool _failed = false;

  bool get _agreed => _terms && _data;

  Future<void> _agree() async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await ref
          .read(onboardingControllerProvider.notifier)
          .finish(studyReminders: _reminders);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    // `go`: Home starts the app, with no way back into onboarding.
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: PrivacyConsentScreen.artHeight,
                      decoration: const BoxDecoration(
                        color: AppColors.sage100,
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.sm),
                        ),
                      ),
                      child: Icon(
                        AppIcons.shieldCheck,
                        size: PrivacyConsentScreen.artIconSize,
                        color: colors.iconAccent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      PrivacyConsentScreen.title,
                      style: AppTypography.h5.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      PrivacyConsentScreen.body,
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.md),
                        ),
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.grey300),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppCheckbox(
                              value: _terms,
                              label: PrivacyConsentScreen.termsLabel,
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(() => _terms = value),
                            ),
                            const SizedBox(height: PrivacyConsentScreen.rowGap),
                            AppCheckbox(
                              value: _data,
                              label: PrivacyConsentScreen.dataLabel,
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(() => _data = value),
                            ),
                            const SizedBox(height: PrivacyConsentScreen.rowGap),
                            AppCheckbox(
                              value: _reminders,
                              label: PrivacyConsentScreen.remindersLabel,
                              onChanged: _saving
                                  ? null
                                  : (value) =>
                                        setState(() => _reminders = value),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_failed) ...[
                      const SizedBox(height: AppSpacing.md),
                      const AppAlert(
                        title: PrivacyConsentScreen.failureTitle,
                        message: 'Check your connection and try again.',
                        tone: AppAlertTone.error,
                        icon: AppIcons.circleX,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    label: PrivacyConsentScreen.agreeLabel,
                    expand: true,
                    onPressed: _agreed && !_saving ? _agree : null,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    // 44 tall; the touch target and node grow to 48 (13.3).
                    child: AppTapTarget(
                      child: Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.push(Routes.privacy),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Text(
                              PrivacyConsentScreen.policyLabel,
                              textAlign: TextAlign.center,
                              style: AppTypography.b4.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
