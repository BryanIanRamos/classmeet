import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/material.dart';
import '../../application/study_materials_providers.dart';
import '../widgets/materials_format.dart';
import 'your_materials_screen.dart';

/// Every material of the student, for "View all" under My Materials'
/// "Browse by tool" (`/study/tool/all`, GAP-12, no frame).
///
/// The tool pages' layout (CS4): a Sage card, then a section per kind that
/// has any ("Reviewers · 4", in "Browse by tool" order) with "See all" to
/// that tool's page and a row per material, as on the tool pages. "Create"
/// is pinned at the bottom. The list loads under a loader; a failed load
/// shows an [ErrorState] with a retry, an empty library an [EmptyState].
class AllMaterialsScreen extends ConsumerWidget {
  const AllMaterialsScreen({super.key});

  static const title = 'All materials';
  static const heading = 'Everything you study';
  static const body = 'Reviewers, quizzes, flashcards and mind maps together.';
  static const seeAllLabel = 'See all';
  static const createLabel = 'Create';
  static const emptyTitle = 'Nothing here yet';
  static const emptyMessage = 'Materials you add or make show up here.';

  /// "Reviewers · 4".
  static String sectionOf(MaterialKind kind, int count) =>
      '${kind.label} · $count';

  /// The key of a kind's section header.
  static Key sectionKeyOf(MaterialKind kind) =>
      ValueKey('all-materials-${kind.name}');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.study);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = ref.watch(studyAllMaterialsProvider);
    final now = ref.watch(clockProvider)();
    void open(String route) => unawaited(context.push<void>(route));
    final List<Widget> children;
    if (materials.value case final list?) {
      children = list.isEmpty
          ? [const EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              for (final kind in MaterialKind.values)
                if (list.where((m) => m.kind == kind).toList() case final ofKind
                    when ofKind.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: SectionHeader(
                      key: sectionKeyOf(kind),
                      title: sectionOf(kind, ofKind.length),
                      actionLabel: seeAllLabel,
                      onActionTap: () => open(Routes.studyTool(kind.name)),
                    ),
                  ),
                  for (final material in ofKind)
                    AppInfoRow(
                      title: YourMaterialsScreen.titleOf(material),
                      caption: YourMaterialsScreen.captionOf(material, now),
                      onTap: () => open(materialRoute(material)),
                    ),
                ],
            ];
    } else if (materials.hasError && !materials.isLoading) {
      children = [
        ErrorState(onRetry: () => ref.invalidate(studyAllMaterialsProvider)),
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
        eyebrow: YourMaterialsScreen.eyebrow,
        title: heading,
        body: body,
        icon: AppIcons.libraryBig,
      ),
      primaryLabel: createLabel,
      onPrimary: () => open(Routes.create),
      children: children,
    );
  }
}
