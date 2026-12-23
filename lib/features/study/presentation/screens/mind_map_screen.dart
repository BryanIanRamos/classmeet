import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/mind_map_providers.dart';
import '../widgets/mind_map_branch_row.dart';

/// The mind map view (v2 CS9 "OSI Model Mind Map", `/study/mind-map/:id`):
/// what a mind-map material opens, from "Your mind maps" (CS8) and the
/// Recently Created cards of My Materials (92). The reader's drawn map (88)
/// stays the Visual tab of a reviewer (INC-76).
///
/// A status page titled with the material ("OSI Model Mind Map"): a Sage
/// card with the map's topic ("NETWORKING"), its root ("OSI Model") and its
/// description, with the open book in the corner, then one row per branch
/// ("07 · Application" over "Services an app uses"), 7 apart, and "Back to
/// mind maps" pinned at the bottom.
///
/// The page loads under a loader; a failed load shows an [ErrorState] with a
/// retry. Back returns to where the page was opened (CS8 in the design);
/// "Back to mind maps" returns to CS8, under the page or opened in its place.
class MindMapScreen extends ConsumerWidget {
  const MindMapScreen({super.key, required this.materialId});

  final String materialId;

  /// The bar title before the material has loaded.
  static const fallbackTitle = 'Mind map';

  /// The card's eyebrow for a map without a topic.
  static const fallbackTopic = 'MIND MAP';

  static const backLabel = 'Back to mind maps';

  /// Gap between the branch rows (spec "Details": 7).
  static const rowGap = 7.0;

  static final mindMapsLocation = Routes.studyTool('mindMap');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(mindMapsLocation);
    }
  }

  void _backToMindMaps(BuildContext context) {
    final router = GoRouter.of(context);
    if (pageUnderIs(router, mindMapsLocation)) {
      router.pop();
    } else {
      router.go(mindMapsLocation);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(mindMapViewProvider(materialId));

    final String title;
    final Widget card;
    final List<Widget> children;
    if (view.value case final value?) {
      final map = value.map;
      title = value.material.title;
      card = AppStatusCard(
        eyebrow: map.topic.isEmpty ? fallbackTopic : map.topic,
        title: map.root.label,
        body: map.description.isEmpty ? null : map.description,
        icon: AppIcons.bookOpen,
      );
      children = [
        if (map.root.children.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, branch) in map.root.children.indexed) ...[
                if (i > 0) const SizedBox(height: rowGap),
                MindMapBranchRow(title: branch.label, caption: branch.caption),
              ],
            ],
          ),
      ];
    } else if (view.hasError && !view.isLoading) {
      title = fallbackTitle;
      card = ErrorState(
        onRetry: () => ref.invalidate(mindMapViewProvider(materialId)),
      );
      children = const [];
    } else {
      title = fallbackTitle;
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
      primaryLabel: backLabel,
      onPrimary: () => _backToMindMaps(context),
      children: children,
    );
  }
}
