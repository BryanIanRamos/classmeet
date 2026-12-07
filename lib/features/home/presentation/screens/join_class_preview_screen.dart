import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../application/join_preview_controller.dart';
import '../widgets/join_class_card.dart';
import '../widgets/join_visibility_row.dart';

/// "Is this your class?" (v2 CF1, `/home/join/preview/:code`): the class a
/// code found, before joining it. Join a class (13.1) opens it for a typed
/// code, Scan class QR (CS1) for a scanned or the sample one; it replaces
/// the provisional confirmation sheet (GAP-20).
///
/// The class card (owl, code and title, teacher and school, term and size),
/// "Your teacher will see" (name and student number, class quiz scores,
/// progress on class materials) and "Stays private" (own reviewers and
/// quizzes; friends, groups and Daily 5), then "Join class" (Talon) over
/// "Not my class" (outline) pinned at the bottom.
///
/// "Join class" joins and opens "You're in" (CS3) in its place; while it
/// runs both buttons wait, and a failed join says so above them. "Not my
/// class" returns to Join a class, Back to the page under it. A class the
/// student is in already reads "You're already in this class" with "Open
/// My Classes" instead of "Join class" (not designed, GAP-59). The lookup
/// shows a loader, and a retryable error when it fails (an unknown code
/// from a link).
///
/// The frame uses the lo-fi "LF" kit (INC-83): the app's bar, the nearest
/// tokens (heading H5 for 22/700, labels B4 semibold Grey-500 for 13/600)
/// and Large buttons (drawn 50 and 53 tall); "Join class" keeps its
/// Grey-900 label on Talon (`AppButtonTone.talonInk`). Content padded
/// 20/16 with 12 between the blocks, as drawn.
class JoinClassPreviewScreen extends ConsumerWidget {
  const JoinClassPreviewScreen({super.key, required this.code});

  final String code;

  static const title = 'Join a class';
  static const heading = 'Is this your class?';
  static const alreadyHeading = "You're already in this class";
  static const teacherSeesLabel = 'Your teacher will see';
  static const privateLabel = 'Stays private';
  static const joinLabel = 'Join class';
  static const notMineLabel = 'Not my class';
  static const openClassesLabel = 'Open My Classes';
  static const joinFailedTitle = "Couldn't join the class";
  static const joinFailedMessage = 'Check your connection and try again.';

  /// "Your teacher will see": icon, title, caption.
  static const teacherSees = [
    (
      AppIcons.circleUser,
      'Your name and student number',
      'Shown on the class list',
    ),
    (
      AppIcons.check,
      'Your scores on class quizzes',
      'Only quizzes assigned in this class',
    ),
    (
      AppIcons.graduationCap,
      'Your progress on class materials',
      'Opened and practiced',
    ),
  ];

  /// "Stays private": icon, title.
  static const staysPrivate = [
    (AppIcons.check, 'Your own reviewers and personal quizzes'),
    (AppIcons.bookOpen, 'Friends, groups, and Daily 5 results'),
  ];

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.joinClass);
    }
  }

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final joined = await ref
        .read(joinPreviewControllerProvider(code).notifier)
        .join();
    if (joined == null || !context.mounted) return;
    context.pushReplacement(Routes.joinClassDone(joined.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final preview = ref.watch(joinPreviewProvider(code));
    final joining = ref.watch(
      joinPreviewControllerProvider(code).select((s) => s.joining),
    );
    final failed = ref.watch(
      joinPreviewControllerProvider(code).select((s) => s.failed),
    );
    final found = preview.value;
    final Widget body;
    if (found != null) {
      body = _details(context, found);
    } else if (preview.hasError && !preview.isLoading) {
      body = ErrorState(
        onRetry: () => ref.invalidate(joinPreviewProvider(code)),
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    }
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            Expanded(
              child: SingleChildScrollView(padding: _padding, child: body),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _padding.left,
                0,
                _padding.right,
                math.max(_padding.bottom, bottomInset),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (failed) ...[
                    const AppAlert(
                      tone: AppAlertTone.error,
                      title: joinFailedTitle,
                      message: joinFailedMessage,
                    ),
                    const SizedBox(height: _gap),
                  ],
                  if (found?.alreadyJoined ?? false)
                    AppButton(
                      label: openClassesLabel,
                      tone: AppButtonTone.talonInk,
                      expand: true,
                      onPressed: () => context.go(Routes.studyClasses),
                    )
                  else
                    AppButton(
                      label: joinLabel,
                      tone: AppButtonTone.talonInk,
                      expand: true,
                      onPressed: found == null || joining
                          ? null
                          : () => _join(context, ref),
                    ),
                  const SizedBox(height: _gap),
                  AppButton(
                    label: notMineLabel,
                    style: AppButtonStyle.outline,
                    expand: true,
                    onPressed: joining
                        ? null
                        : () =>
                              popBackTo(GoRouter.of(context), Routes.joinClass),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(BuildContext context, JoinPreview found) {
    final colors = context.colors;
    final label = AppTypography.b4.copyWith(
      color: colors.textSecondary,
      fontWeight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          found.alreadyJoined ? alreadyHeading : heading,
          style: AppTypography.h5.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: _gap),
        JoinClassCard(studyClass: found.studyClass),
        const SizedBox(height: _gap),
        Text(teacherSeesLabel, style: label),
        for (final (icon, title, caption) in teacherSees) ...[
          const SizedBox(height: _gap),
          JoinVisibilityRow(icon: icon, title: title, caption: caption),
        ],
        const SizedBox(height: _gap),
        Text(privateLabel, style: label),
        for (final (icon, title) in staysPrivate) ...[
          const SizedBox(height: _gap),
          JoinVisibilityRow(icon: icon, title: title),
        ],
      ],
    );
  }
}
