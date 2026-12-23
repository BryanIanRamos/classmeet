import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/material.dart';
import '../../application/ai_tool_controller.dart';

/// "Visual summary ready" (v2 CP7, `/create/visual/ready/:materialId`): what
/// "Generate mind map" (CP6) opens for its reviewer.
///
/// A status page: a Sprout card ("COMPUTER BASICS · MIND MAP", the summary's
/// title "Input → Process → Output", its line, the check), one row per idea
/// ("Input" over "Keyboard and mouse"), and "Open in reviewer" (→ the
/// reviewer's Visual tab, 88). Back returns to "Create visual summary", as
/// the prototype does.
///
/// It loads under a loader; a failed load retries; a summary without ideas
/// says so (provisional, GAP-56).
class VisualSummaryReadyScreen extends ConsumerWidget {
  const VisualSummaryReadyScreen({super.key, required this.materialId});

  final String materialId;

  static const title = 'Visual summary ready';
  static const openLabel = 'Open in reviewer';

  /// A summary without ideas. Provisional (GAP-56).
  static const emptyTitle = 'Nothing to map yet';
  static const emptyMessage = 'The main ideas of this reviewer show up here.';

  /// "COMPUTER BASICS · MIND MAP".
  static String eyebrowOf(StudyMaterial material) =>
      '${material.title.toUpperCase()} · MIND MAP';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.createVisualSummary);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(visualSummaryReadyProvider(materialId));
    final Widget card;
    final List<Widget> children;
    if (view.value case (:final material, :final summary)) {
      card = AppStatusCard(
        eyebrow: eyebrowOf(material),
        title: summary.title,
        body: summary.intro,
        icon: AppIcons.circleCheck,
        tone: AppStatusTone.sprout,
      );
      children = summary.ideas.isEmpty
          ? const [EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              for (final idea in summary.ideas)
                AppInfoRow(title: idea.title, caption: idea.detail),
            ];
    } else if (view.hasError && !view.isLoading) {
      card = ErrorState(
        onRetry: () => ref.invalidate(visualSummaryReadyProvider(materialId)),
      );
      children = const [];
    } else {
      card = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
      children = const [];
    }
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: card,
      primaryLabel: openLabel,
      onPrimary: () => context.go(Routes.reader(materialId, tab: 'visual')),
      children: children,
    );
  }
}
