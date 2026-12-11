import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/wallet.dart';
import '../../application/home_providers.dart';

/// Talon history (v2 AH4, `/home/talons/history`, replaces GAP-10): the
/// status page behind "View Talon history" on Talon credits (14).
///
/// A Talon card ("TALON ACTIVITY", "Talon history", the trophy glyph), one
/// row per change of the balance, newest first ("Today · Added +50" over
/// "Daily General Knowledge Quiz", "Today · Used −2" over what the talons
/// paid for), and "Back to Talon credits" pinned at the bottom.
///
/// A row's day is counted from [clockProvider]: Today, Yesterday, This week
/// (up to 6 days back), else Earlier. The list loads under a loader; a failed
/// load shows an [ErrorState] with a retry, and no entries an [EmptyState]
/// (provisional copy: the design has none, GAP-48).
class TalonHistoryScreen extends ConsumerWidget {
  const TalonHistoryScreen({super.key});

  static const title = 'Talon history';
  static const eyebrow = 'TALON ACTIVITY';
  static const heading = 'Talon history';
  static const body = 'See what added or used your Talons.';
  static const backLabel = 'Back to Talon credits';

  /// Copy of the empty history. Provisional (GAP-48).
  static const emptyTitle = 'No talons yet';
  static const emptyMessage = 'Talons you buy or use on AI tools show up here.';

  /// "Today", "Yesterday", "This week" (2 to 6 days back) or "Earlier", by
  /// calendar day. A time after [now] counts as today.
  static String whenOf(DateTime at, DateTime now) {
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    // Calendar days apart, safe across a daylight-saving change.
    final days = (today.difference(day).inHours / 24).round();
    return switch (days) {
      <= 0 => 'Today',
      1 => 'Yesterday',
      <= 6 => 'This week',
      _ => 'Earlier',
    };
  }

  /// "Today · Added +50" or "Yesterday · Used −2" (a true minus sign). Talons
  /// are paid only (D-33): they are added (a pack, a refund), never earned.
  static String titleOf(TalonEntry entry, DateTime now) {
    final change = entry.earned
        ? 'Added +${entry.amount}'
        : 'Used −${-entry.amount}';
    return '${whenOf(entry.at, now)} · $change';
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.talonCredits);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(talonHistoryProvider);
    final now = ref.watch(clockProvider)();
    final List<Widget> children;
    if (history.value case final entries?) {
      children = entries.isEmpty
          ? const [EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              for (final entry in entries)
                AppInfoRow(title: titleOf(entry, now), caption: entry.source),
            ];
    } else if (history.hasError && !history.isLoading) {
      children = [
        ErrorState(onRetry: () => ref.invalidate(talonHistoryProvider)),
      ];
    } else {
      children = const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: const AppStatusCard(
        eyebrow: eyebrow,
        title: heading,
        body: body,
        icon: AppIcons.trophy,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: backLabel,
      onPrimary: () => _back(context),
      children: children,
    );
  }
}
