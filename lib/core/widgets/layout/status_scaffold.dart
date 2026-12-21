import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../buttons/app_button.dart';
import '../navigation/app_navbar_top.dart';

/// The v2 status page (about 30 NEW frames: AH1–AH8, CS1–CS5, CS8–CS12,
/// CP1–CP12, AQ3/AQ4): a top bar with back and [title], then a scrolling
/// column with the [card] (an `AppStatusCard`) and the [children] (usually
/// `AppInfoRow`s), and one or two large buttons pinned at the bottom.
///
/// Geometry (AH1, 428 wide, plain white): bar 48; content 24 from the sides
/// and 18 from the top ("Main content" pad 18/24), 20 under the card, 10
/// between the children ("Details" gap 10). The actions ("Screen actions"
/// pad 8/24/0/24 gap 8) are inset 24 with 8 above, 8 between and 8 under,
/// then the home-indicator area: the larger of 24 (as drawn) and the bottom
/// safe-area inset. The primary button is Large, filled Sage; the secondary
/// Large, outlined Plume. A null [onPrimary] disables the primary button.
///
/// A [footer] goes full width between the content and the actions, pinned
/// like them: the reviewer editor's formatting bar over the keyboard (D-42).
class StatusScaffold extends StatelessWidget {
  const StatusScaffold({
    super.key,
    required this.title,
    required this.card,
    this.children = const [],
    this.onBack,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.footer,
  }) : assert(secondaryLabel == null || primaryLabel != null);

  final String title;
  final Widget card;
  final List<Widget> children;
  final VoidCallback? onBack;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Widget? footer;

  /// Content inset at the sides and the top.
  static const sideInset = AppSpacing.xl;
  static const topInset = 18.0;

  /// Gap under the card, and between the children.
  static const cardGap = AppSpacing.lg;
  static const childGap = 10.0;

  /// Gap above, between and under the action buttons.
  static const actionGap = AppSpacing.xs;

  /// The home-indicator area drawn under the actions.
  static const homeIndicatorHeight = AppSpacing.xl;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final primaryLabel = this.primaryLabel;
    final secondaryLabel = this.secondaryLabel;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: title, onBack: onBack),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  sideInset,
                  topInset,
                  sideInset,
                  topInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    card,
                    for (final (i, child) in children.indexed) ...[
                      SizedBox(height: i == 0 ? cardGap : childGap),
                      child,
                    ],
                  ],
                ),
              ),
            ),
            ?footer,
            Padding(
              padding: EdgeInsets.fromLTRB(
                sideInset,
                primaryLabel == null ? 0 : actionGap,
                sideInset,
                (primaryLabel == null ? 0 : actionGap) +
                    math.max(homeIndicatorHeight, bottomInset),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (primaryLabel != null)
                    AppButton(
                      key: const ValueKey('status-primary'),
                      label: primaryLabel,
                      onPressed: onPrimary,
                      expand: true,
                    ),
                  if (secondaryLabel != null) ...[
                    const SizedBox(height: actionGap),
                    AppButton(
                      key: const ValueKey('status-secondary'),
                      label: secondaryLabel,
                      onPressed: onSecondary,
                      style: AppButtonStyle.outline,
                      tone: AppButtonTone.plume,
                      expand: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
