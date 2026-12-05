import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';

/// Settings (`/profile/settings`, opened from Profile).
///
/// Provisional (GAP-07): no design exists for settings, so the page is built
/// from core widgets only. It shows a notice, links to Terms and Privacy
/// Policy (both coming-soon pages) and a static version row.
///
/// Back pops, or goes to Profile when nothing is under the screen (a deep
/// link).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const title = 'Settings';

  /// Copy. Provisional (GAP-07).
  static const noticeTitle = "Settings aren't designed yet.";
  static const termsLabel = 'Terms';
  static const privacyLabel = 'Privacy Policy';
  static const versionLabel = 'Version';
  static const versionValue = '0.1 · sample data';

  /// Space around the page and between its parts.
  static const gap = AppSpacing.md;

  /// Space between two rows.
  static const rowGap = AppSpacing.xs;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      const _Row(label: termsLabel, route: Routes.terms),
      const SizedBox(height: rowGap),
      const _Row(label: privacyLabel, route: Routes.privacy),
      const SizedBox(height: rowGap),
      const AppListRow(title: versionLabel, trailingText: versionValue),
    ];
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            const Padding(
              padding: EdgeInsets.fromLTRB(gap, gap, gap, 0),
              child: AppAlert(title: noticeTitle, tone: AppAlertTone.info),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(gap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A placeholder row that opens [route].
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.route});

  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return AppListRow(
      title: label,
      showChevron: true,
      onTap: () => context.push(route),
    );
  }
}
