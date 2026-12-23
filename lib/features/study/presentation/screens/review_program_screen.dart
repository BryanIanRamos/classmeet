import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/review_center.dart';
import '../../application/review_center_providers.dart';
import '../widgets/review_program_row.dart';

/// One program of a review center (GAP-77,
/// `/study/review-center/:centerId/program/:programId`, no frame), from its
/// Programs row on CF7.
///
/// A status page: a Sage card with the center, the program ("FAR ·
/// Financial Accounting") and its row's line ("Prof. Dela Peña · 12
/// modules · 40% done"), then a row per module ("1. Conceptual
/// Framework"): "Done" for the ones finished, "Up next" for the first one
/// left, and "In Mock board exam 2" on those the next mock exam covers. A
/// program the center keeps no module titles for lists "Module 1"…
///
/// Loading shows a loader; a failed load, or a program the center doesn't
/// have, an [ErrorState] whose retry loads again.
class ReviewProgramScreen extends ConsumerWidget {
  const ReviewProgramScreen({
    super.key,
    required this.centerId,
    required this.programId,
  });

  final String centerId;
  final String programId;

  static const title = 'Program';
  static const doneLabel = 'Done';
  static const nextLabel = 'Up next';

  /// "1. Conceptual Framework", or "Module 1" without titles.
  static String moduleTitleOf(ReviewProgram program, int index) =>
      index < program.modules.length
      ? '${index + 1}. ${program.modules[index]}'
      : 'Module ${index + 1}';

  /// "Done", "Up next · In Mock board exam 2", or null.
  static String? moduleLineOf(
    ReviewProgram program,
    int index,
    ReviewMockExam? exam,
  ) {
    final inExam = exam != null && index < (exam.coverage[program.id] ?? 0);
    final parts = [
      if (index < program.modulesDone)
        doneLabel
      else if (index == program.modulesDone)
        nextLabel,
      if (inExam) 'In ${exam.title}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static Key moduleKeyOf(int index) => ValueKey('review-module-$index');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reviewCenterProvider(centerId);
    final view = ref.watch(provider);
    final center = view.value;
    final program = center?.programs
        .where((p) => p.id == programId)
        .firstOrNull;
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.reviewCenter(centerId));
      }
    }

    if (center == null || program == null) {
      final failed = center != null || (view.hasError && !view.isLoading);
      return StatusScaffold(
        title: title,
        onBack: back,
        card: const AppStatusCard(
          eyebrow: 'REVIEW CENTER',
          title: title,
          icon: AppIcons.bookOpen,
        ),
        children: [
          if (failed)
            ErrorState(onRetry: () => ref.invalidate(provider))
          else
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: AppLoader()),
            ),
        ],
      );
    }
    final exam = center.nextMockExam;
    return StatusScaffold(
      title: title,
      onBack: back,
      card: AppStatusCard(
        eyebrow: center.name.toUpperCase(),
        title: ReviewProgramRow.titleOf(program),
        body: ReviewProgramRow.subtitleOf(program),
        icon: program.format == ReviewProgramFormat.lectures
            ? AppIcons.user
            : AppIcons.bookOpen,
      ),
      children: [
        for (var i = 0; i < program.moduleCount; i++)
          AppInfoRow(
            key: moduleKeyOf(i),
            title: moduleTitleOf(program, i),
            caption: moduleLineOf(program, i, exam),
          ),
      ],
    );
  }
}
