import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';

/// A Settings page (GAP-74, no frames): the back bar with [title], then
/// [view]'s content built by [content] in a padded list, a loader while it
/// loads, or an [ErrorState] whose retry calls [onRetry]. Back pops, or goes
/// to Settings on a deep link.
class SettingsPage<T> extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.view,
    required this.content,
    required this.onRetry,
  });

  final String title;
  final AsyncValue<T> view;
  final List<Widget> Function(T value) content;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final value = view.value;
    final Widget body;
    if (value != null) {
      body = ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: content(value),
      );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: onRetry),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(
              title: title,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.settings);
                }
              },
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A group's title on a Settings page, with an optional line under it.
class SettingsGroupTitle extends StatelessWidget {
  const SettingsGroupTitle({super.key, required this.title, this.line});

  final String title;
  final String? line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = this.line;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
          ),
          if (line != null)
            Text(
              line,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
        ],
      ),
    );
  }
}
