import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../../profile/application/profile_providers.dart';
import '../widgets/create_tool_route.dart';
import '../widgets/generation_interrupted_page.dart';

/// "Not enough Talons" (v2 CP11): what Continue on the quiz preview (116,
/// `/create/quiz/short`) and Generate on a paid tool's setup page (`…/short`
/// under it) open when the balance is below the cost.
///
/// A status page: a Talon card ("AI CREATION", "You're short on credits",
/// "This quiz costs 2 Talons. Get more Talons or use the free manual
/// editor.", the warning triangle), "Available balance" ("0 Talons"), then
/// "Get more Talons" (→ the wallet's packs and Premium, PP2; the balance
/// reloads on return) over "Create manually" (→ the manual quiz editor, CP1,
/// in its place). The design's "View ways to earn" and "Earn more credits"
/// went with the free Talons: they are paid only (D-33).
/// Back returns to the page under it (116 or the setup page), as the
/// prototype does.
class NotEnoughTalonsScreen extends ConsumerWidget {
  const NotEnoughTalonsScreen({super.key, required this.tool});

  final CreateTool tool;

  static const title = 'Not enough Talons';
  static const eyebrow = 'AI CREATION';
  static const heading = "You're short on credits";
  static const balanceLabel = 'Available balance';
  static const earnLabel = 'Get more Talons';
  static const manualLabel = 'Create manually';

  /// "This quiz costs 2 Talons. Get more Talons or use the free manual
  /// editor."
  static String bodyOf(CreateTool tool) =>
      'This ${creationNounOf(tool)} costs '
      '${countNoun(tool.talonCost ?? 0, 'Talon')}. Get more Talons or use '
      'the free manual editor.';

  /// "0 Talons" (the design's "0 Talons in this example").
  static String balanceOf(int talons) => countNoun(talons, 'Talon');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        tool == CreateTool.quizzes ? Routes.quizPreview : createToolRoute(tool),
      );
    }
  }

  Future<void> _earn(BuildContext context, WidgetRef ref) async {
    await context.push<Object?>(Routes.wallet);
    if (context.mounted) ref.invalidate(walletProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final Widget row;
    if (wallet.value case final wallet?) {
      row = AppInfoRow(title: balanceLabel, caption: balanceOf(wallet.talons));
    } else if (wallet.hasError && !wallet.isLoading) {
      row = ErrorState(onRetry: () => ref.invalidate(walletProvider));
    } else {
      row = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    }
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: heading,
        body: bodyOf(tool),
        icon: AppIcons.triangleAlert,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: earnLabel,
      onPrimary: () => _earn(context, ref),
      secondaryLabel: manualLabel,
      onSecondary: () => context.go(Routes.manualQuiz),
      children: [row],
    );
  }
}
