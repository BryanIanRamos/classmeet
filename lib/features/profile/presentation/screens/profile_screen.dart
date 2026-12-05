import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/profile.dart';
import '../../../../data/providers.dart';
import '../../../auth/application/session_controller.dart';
import '../../application/profile_providers.dart';

/// Profile (`/profile`, opened from the avatar on Home and Study).
///
/// Provisional (GAP-07): no design exists for this page, so it is built from
/// core widgets only. It shows a notice, the signed-in user, placeholder rows
/// that open the wallet, classes, downloads and settings, and a log-out
/// button. Loading shows an [AppLoader]; a failed load shows an [ErrorState]
/// whose retry reloads the profile.
///
/// Back pops, or goes to Home when nothing is under the screen (a deep link).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const title = 'Profile';

  /// Copy. Provisional (GAP-07).
  static const noticeTitle =
      "Profile isn't designed yet. These rows are placeholders.";
  static const logOutLabel = 'Log out';

  /// Space around the page and between its parts.
  static const gap = AppSpacing.md;

  /// Space between two rows.
  static const rowGap = AppSpacing.xs;

  /// Size of the avatar at the top of the page. Provisional (GAP-07).
  static const avatarSize = AppAvatarSize.large;

  /// Separator between the parts of the detail line.
  static const detailSeparator = ' · ';

  /// The detail line under the username: nickname, programme and school, with
  /// empty parts skipped (e.g. "Owl_4821 · BSIT 2A · CSU").
  static String detailLine(UserProfile user) => [
    user.nickname,
    user.programLabel,
    user.schoolShort,
  ].where((part) => part.isNotEmpty).join(detailSeparator);

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _logOut(WidgetRef ref) async {
    // Read both before the await: the screen may be gone once the session
    // changes and the router moves away.
    final auth = ref.read(authRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    await auth.logOut();
    session.signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    final Widget body;
    if (profile.hasValue) {
      body = _Content(user: profile.requireValue, onLogOut: () => _logOut(ref));
    } else if (profile.hasError && !profile.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(onRetry: () => ref.invalidate(profileProvider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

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
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.user, required this.onLogOut});

  final UserProfile user;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final detail = ProfileScreen.detailLine(user);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ProfileScreen.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: user.avatarAsset == null
                ? AppAvatar.letter(
                    letter: user.username,
                    size: ProfileScreen.avatarSize,
                  )
                : AppAvatar.image(
                    imageProvider: AssetImage(user.avatarAsset!),
                    size: ProfileScreen.avatarSize,
                  ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            user.username,
            textAlign: TextAlign.center,
            style: AppTypography.h3.copyWith(color: colors.textPrimary),
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              textAlign: TextAlign.center,
              style: AppTypography.b2.copyWith(color: colors.textGrey),
            ),
          const SizedBox(height: ProfileScreen.gap),
          const _Row(
            icon: AppIcons.coins,
            label: 'Talon credits',
            route: Routes.talonCredits,
          ),
          const SizedBox(height: ProfileScreen.rowGap),
          const _Row(
            icon: AppIcons.libraryBig,
            label: 'My classes',
            route: Routes.studyClasses,
            isTabRoot: true,
          ),
          const SizedBox(height: ProfileScreen.rowGap),
          const _Row(
            icon: AppIcons.fileText,
            label: 'Downloads',
            route: Routes.downloads,
          ),
          const SizedBox(height: ProfileScreen.rowGap),
          const _Row(
            icon: AppIcons.layers,
            label: 'Settings',
            route: Routes.settings,
          ),
          const SizedBox(height: ProfileScreen.gap),
          AppButton(
            label: ProfileScreen.logOutLabel,
            style: AppButtonStyle.outline,
            expand: true,
            onPressed: onLogOut,
          ),
        ],
      ),
    );
  }
}

/// A placeholder row that opens [route].
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.route,
    this.isTabRoot = false,
  });

  final IconData icon;
  final String label;
  final String route;

  /// A tab root lives in the tab shell, so it is shown with `go` (a push of
  /// it duplicates the shell's navigator).
  final bool isTabRoot;

  @override
  Widget build(BuildContext context) {
    return AppListRow(
      leadingIcon: icon,
      title: label,
      showChevron: true,
      onTap: () => isTabRoot ? context.go(route) : context.push(route),
    );
  }
}
