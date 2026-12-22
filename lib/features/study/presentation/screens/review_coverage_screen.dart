import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/review_center.dart';
import '../../application/review_center_providers.dart';
import '../widgets/review_mock_exam_card.dart';
import '../widgets/review_program_row.dart';
import 'review_program_screen.dart';

/// What the next mock exam covers (GAP-77,
/// `/study/review-center/:centerId/coverage`, no frame), from "View
/// coverage" on CF7's mock exam card.
///
/// A status page: a Talon card with the exam ("Mock board exam 2") and its
/// line ("Sat, Oct 18 · 8:00 AM · On-site or in the app · 100 items"), then
/// for each program it covers a heading ("FAR · Financial Accounting")
/// over "Modules 1–6 · 4 of 6 done", and its modules, marked "Done" or "To
/// review". A row opens the program. No mock exam coming up shows an
/// [EmptyState]; a failed load an [ErrorState] with a retry.
class ReviewCoverageScreen extends ConsumerWidget {
  const ReviewCoverageScreen({super.key, required this.centerId});

  final String centerId;

  static const title = 'Exam coverage';
  static const doneLabel = 'Done';
  static const reviewLabel = 'To review';
  static const noExamTitle = 'No mock exam coming up';
  static const noExamMessage =
      'When your review center sets the next one, what it covers shows here.';

  /// "Modules 1–6 · 4 of 6 done" (or "Module 1 · …").
  static String rangeOf(ReviewProgram program, int covered) {
    final done = program.modulesDone.clamp(0, covered);
    final range = covered == 1 ? 'Module 1' : 'Modules 1–$covered';
    return '$range · $done of $covered done';
  }

  /// "3 programs · 11 modules".
  static String totalOf(int programs, int modules) =>
      '${countNoun(programs, 'program')} · ${countNoun(modules, 'module')}';

  static Key programKeyOf(String programId) =>
      ValueKey('coverage-program-$programId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reviewCenterProvider(centerId);
    final view = ref.watch(provider);
    final center = view.value;
    final exam = center?.nextMockExam;
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.reviewCenter(centerId));
      }
    }

    if (center == null || exam == null) {
      return StatusScaffold(
        title: title,
        onBack: back,
        card: const AppStatusCard(
          eyebrow: 'MOCK BOARD EXAM',
          title: title,
          icon: AppIcons.clipboardCheck,
          tone: AppStatusTone.talon,
        ),
        children: [
          if (center != null)
            const EmptyState(title: noExamTitle, message: noExamMessage)
          else if (view.hasError && !view.isLoading)
            ErrorState(onRetry: () => ref.invalidate(provider))
          else
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: AppLoader()),
            ),
        ],
      );
    }
    final covered = [
      for (final program in center.programs)
        if ((exam.coverage[program.id] ?? 0) case final n when n > 0)
          (program, n.clamp(1, program.moduleCount)),
    ];
    final colors = context.colors;
    return StatusScaffold(
      title: title,
      onBack: back,
      card: AppStatusCard(
        eyebrow: exam.title.toUpperCase(),
        title: totalOf(covered.length, covered.fold(0, (sum, c) => sum + c.$2)),
        body: ReviewMockExamCard.metaOf(exam),
        icon: AppIcons.clipboardCheck,
        tone: AppStatusTone.talon,
      ),
      children: [
        for (final (program, n) in covered) ...[
          Padding(
            key: programKeyOf(program.id),
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ReviewProgramRow.titleOf(program),
                  style: AppTypography.s1.copyWith(color: colors.textPrimary),
                ),
                Text(
                  rangeOf(program, n),
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          for (var i = 0; i < n; i++)
            AppInfoRow(
              title: ReviewProgramScreen.moduleTitleOf(program, i),
              caption: i < program.modulesDone ? doneLabel : reviewLabel,
              onTap: () =>
                  context.push(Routes.reviewProgram(centerId, program.id)),
            ),
        ],
      ],
    );
  }
}
