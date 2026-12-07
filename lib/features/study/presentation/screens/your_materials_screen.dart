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
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../../../data/models/material.dart';
import '../../../create/presentation/widgets/create_tool_route.dart';
import '../../application/study_materials_providers.dart';
import '../widgets/materials_format.dart';

/// The copy and the action of one tool page.
enum MaterialToolPage {
  /// "Your reviewers" (v2 CS4, `/study/tool/reviewer`): "Add reviewer" → 86.
  reviewers(
    kind: MaterialKind.reviewer,
    title: 'Reviewers',
    heading: 'Your reviewers',
    body: 'Pick up a reviewer or bring in your notes.',
    icon: AppIcons.bookOpen,
    actionLabel: 'Add reviewer',
    emptyTitle: 'No reviewers yet',
    emptyMessage: 'Reviewers you add or make show up here.',
  ),

  /// "Your mind maps" (v2 CS8, `/study/tool/mindMap`): "Create a visual
  /// summary" → its Create tool (CP6, `/create/visual`).
  mindMaps(
    kind: MaterialKind.mindMap,
    title: 'Mind maps',
    heading: 'Your mind maps',
    body: 'Review concepts and the connections between them.',
    icon: AppIcons.network,
    actionLabel: 'Create a visual summary',
    emptyTitle: 'No mind maps yet',
    emptyMessage: 'Visual summaries you make show up here.',
  );

  const MaterialToolPage({
    required this.kind,
    required this.title,
    required this.heading,
    required this.body,
    required this.icon,
    required this.actionLabel,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final MaterialKind kind;
  final String title;
  final String heading;
  final String body;
  final IconData icon;
  final String actionLabel;

  /// Copy of an empty list. Provisional (GAP-51).
  final String emptyTitle;
  final String emptyMessage;

  /// The page of a study tool key ("reviewer", "mindMap"), or null.
  static MaterialToolPage? ofTool(String tool) {
    for (final page in values) {
      if (page.kind.name == tool) return page;
    }
    return null;
  }

  /// Where the bottom button goes.
  String get actionRoute => switch (this) {
    reviewers => Routes.addReviewer,
    mindMaps => createToolRoute(CreateTool.visualSummaries),
  };
}

/// A study tool's own page (v2 CS4 "Your reviewers", CS8 "Your mind maps";
/// CS5 is [YourQuizzesScreen]): from the "Browse by tool" tiles of My
/// Materials (92, GAP-12).
///
/// A Sage card ("MY MATERIALS", the heading, the tool's glyph), one row per
/// material of the kind ("Week 1: Computer Basics  ›" over "ITE13 · 40%
/// read"; a mind map's row reads its summary, "Networking · 7 layers"), and
/// the tool's action pinned at the bottom. A row opens the material: a
/// reviewer in the reader (87), a mind map in its Visual tab.
///
/// The list loads under a loader; a failed load shows an [ErrorState] with a
/// retry, and none of the kind an [EmptyState] (provisional copy, GAP-51).
class YourMaterialsScreen extends ConsumerWidget {
  const YourMaterialsScreen({super.key, required this.page});

  final MaterialToolPage page;

  static const eyebrow = 'MY MATERIALS';

  /// "Week 1: Computer Basics", or the title alone without a week.
  static String titleOf(StudyMaterial material) => material.week == null
      ? material.title
      : 'Week ${material.week}: ${material.title}';

  /// "ITE13 · 40% read", "ITE13 · Created 3 days ago", or the material's own
  /// summary ("Networking · 7 layers").
  static String captionOf(StudyMaterial material, DateTime now) {
    final summary = material.summary;
    if (summary != null) return summary;
    final progress = (material.fraction * 100).round();
    return [
      ?material.classId?.toUpperCase(),
      if (progress > 0)
        '$progress% read'
      else
        createdLabel(material.createdAt, now),
    ].join(' · ');
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.study);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = ref.watch(studyToolMaterialsProvider(page.kind));
    final now = ref.watch(clockProvider)();
    final List<Widget> children;
    if (materials.value case final list?) {
      children = list.isEmpty
          ? [EmptyState(title: page.emptyTitle, message: page.emptyMessage)]
          : [
              for (final material in list)
                AppInfoRow(
                  title: titleOf(material),
                  caption: captionOf(material, now),
                  onTap: () =>
                      unawaited(context.push<void>(materialRoute(material))),
                ),
            ];
    } else if (materials.hasError && !materials.isLoading) {
      children = [
        ErrorState(
          onRetry: () => ref.invalidate(studyToolMaterialsProvider(page.kind)),
        ),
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
      title: page.title,
      onBack: () => _back(context),
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: page.heading,
        body: page.body,
        icon: page.icon,
      ),
      primaryLabel: page.actionLabel,
      onPrimary: () => unawaited(context.push<void>(page.actionRoute)),
      children: children,
    );
  }
}
