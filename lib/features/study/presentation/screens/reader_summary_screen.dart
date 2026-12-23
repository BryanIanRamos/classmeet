import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/material.dart';
import '../../application/reader_pages_providers.dart';

/// "WEEK 1 · SUMMARY", "WEEK 1 · WORKED EXAMPLE": the eyebrow of a reader
/// page for [material], or the [kind] alone without a week.
String readerPageEyebrow(StudyMaterial material, String kind) {
  final week = material.week;
  return week == null ? kind : 'WEEK $week · $kind';
}

/// "Back to reader" on a reader page: back to the reader of [materialId]
/// under the page, or the reader opened in its place.
void backToReader(BuildContext context, String materialId) {
  final router = GoRouter.of(context);
  final reader = Routes.reader(materialId);
  if (pageUnderIs(router, reader)) {
    router.pop();
  } else {
    router.go(reader);
  }
}

/// The reviewer's summary (v2 CS10, `/study/reader/:id/summary`, replaces the
/// reader's Summary "coming soon", GAP-11): what the reader's Summary tab
/// opens (87–89, 91).
///
/// A status page titled with the reviewer ("Computer Basics"): a Sage card
/// ("WEEK 1 · SUMMARY", the reviewer's title, the summary's intro, the open
/// book), one row per key point ("The CPU" over its line), 10 apart, and
/// "Back to reader" pinned at the bottom.
///
/// The page loads under a loader; a failed load shows an [ErrorState] with a
/// retry, and a summary without points an [EmptyState] (provisional,
/// GAP-53). Back and "Back to reader" return to the reader.
class ReaderSummaryScreen extends ConsumerWidget {
  const ReaderSummaryScreen({super.key, required this.materialId});

  final String materialId;

  static const fallbackTitle = 'Summary';
  static const eyebrowKind = 'SUMMARY';
  static const backLabel = 'Back to reader';

  /// Provisional copy of a summary without points (GAP-53).
  static const emptyTitle = 'No summary yet';
  static const emptyMessage = 'The key points of this reviewer show up here.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(readerSummaryProvider(materialId));

    final String title;
    final Widget card;
    final List<Widget> children;
    if (view.value case final value?) {
      final (:material, :summary) = value;
      title = material.title;
      card = AppStatusCard(
        eyebrow: readerPageEyebrow(material, eyebrowKind),
        title: material.title,
        body: summary.intro,
        icon: AppIcons.bookOpen,
      );
      children = summary.points.isEmpty
          ? const [EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              for (final point in summary.points)
                AppInfoRow(title: point.title, caption: point.detail),
            ];
    } else if (view.hasError && !view.isLoading) {
      title = fallbackTitle;
      card = ErrorState(
        onRetry: () => ref.invalidate(readerSummaryProvider(materialId)),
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
      onBack: () => backToReader(context, materialId),
      card: card,
      primaryLabel: backLabel,
      onPrimary: () => backToReader(context, materialId),
      children: children,
    );
  }
}
