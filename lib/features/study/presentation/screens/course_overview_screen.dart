import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/material.dart';
import '../../../../data/models/study_class.dart';
import '../../application/classes_providers.dart';
import '../widgets/course_banner.dart';
import '../widgets/course_reviewer_row.dart';
import '../widgets/course_stat_tabs.dart';

/// Course overview (frame 85): a back bar with the course title, the course
/// banner, the four count tiles, and "Weekly reviewers" with "+ Add" and a
/// row per reviewer, in week order.
///
/// The course comes from [courseProvider]: a loader while it loads, an
/// [ErrorState] with retry if that fails, and the same for an unknown
/// [courseId] (the repository throws a `RepositoryException`). The back bar
/// stays in every state. The reviewers come from [courseReviewersProvider],
/// which loads with the course but fails on its own: while they load the list
/// shows a loader, if they fail an [ErrorState] that retries only the list,
/// and with none an [EmptyState] line.
///
/// Navigation: back pops, or goes to My Classes when nothing is under the
/// screen (a deep link); "+ Add" opens Add reviewer; a reviewer opens the
/// reader; the quizzes and sets tiles open Your quizzes (CS5) and Flashcards
/// (CS6), the planner tile the study planner (AP6), instead of switching
/// content. Add reviewer does not get the course
/// yet, so its "Save to" cannot start on this class.
///
/// The empty and error copy is provisional (GAP-21).
class CourseOverviewScreen extends ConsumerWidget {
  const CourseOverviewScreen({super.key, required this.courseId});

  final String courseId;

  /// Space around the page, and between the banner, the tiles, the section
  /// header and the rows (spec 85, "Frame 1147": padding 16, gap 16).
  static const gap = AppSpacing.md;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyClasses);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider(courseId));
    // Watched here too, so the list loads with the course and not after it.
    final reviewers = ref.watch(courseReviewersProvider(courseId));

    final Widget body;
    if (course.hasError && !course.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(
            onRetry: () => ref.invalidate(courseProvider(courseId)),
          ),
        ),
      );
    } else if (course.hasValue) {
      body = _CourseContent(
        course: course.requireValue,
        reviewers: reviewers,
        onRetryReviewers: () =>
            ref.invalidate(courseReviewersProvider(courseId)),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppNavbarTop(
              title: course.value?.title,
              onBack: () => _back(context),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// The page once the course is known: everything under the back bar.
class _CourseContent extends StatelessWidget {
  const _CourseContent({
    required this.course,
    required this.reviewers,
    required this.onRetryReviewers,
  });

  final StudyClass course;
  final AsyncValue<List<StudyMaterial>> reviewers;
  final VoidCallback onRetryReviewers;

  void _openTool(BuildContext context, CourseStat stat) {
    final tool = stat.tool;
    final route = stat == CourseStat.planner
        ? Routes.studyPlan
        : (tool == null ? null : Routes.studyTool(tool));
    if (route != null) unawaited(context.push<void>(route));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      // The last row clears the system navigation bar.
      padding: EdgeInsets.fromLTRB(
        CourseOverviewScreen.gap,
        CourseOverviewScreen.gap,
        CourseOverviewScreen.gap,
        CourseOverviewScreen.gap + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        CourseBanner(course: course),
        const SizedBox(height: CourseOverviewScreen.gap),
        CourseStatTabs(
          course: course,
          onOpen: (stat) => _openTool(context, stat),
        ),
        const SizedBox(height: CourseOverviewScreen.gap),
        _ReviewersHeader(onAdd: () => context.push(Routes.addReviewer)),
        const SizedBox(height: CourseOverviewScreen.gap),
        _ReviewerList(reviewers: reviewers, onRetry: onRetryReviewers),
      ],
    );
  }
}

/// "Weekly reviewers" and the small "+ Add" button (frame 85, "Frame 1209").
class _ReviewersHeader extends StatelessWidget {
  const _ReviewersHeader({required this.onAdd});

  final VoidCallback onAdd;

  /// Gap between the title and the button (Figma gap 10).
  static const gap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Weekly reviewers',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.s1.copyWith(color: context.colors.textPrimary),
          ),
        ),
        const SizedBox(width: gap),
        AppButton(
          label: 'Add',
          leadingIcon: AppIcons.plus,
          size: AppButtonSize.tiny,
          onPressed: onAdd,
        ),
      ],
    );
  }
}

/// The reviewer rows, 16 apart, or the state that stands in for them.
class _ReviewerList extends StatelessWidget {
  const _ReviewerList({required this.reviewers, required this.onRetry});

  final AsyncValue<List<StudyMaterial>> reviewers;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (reviewers.hasError && !reviewers.isLoading) {
      return ErrorState(onRetry: onRetry);
    }
    if (!reviewers.hasValue) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    }
    final items = reviewers.requireValue;
    if (items.isEmpty) {
      return const EmptyState(
        title: 'No reviewers yet',
        message: 'Tap Add to bring in your notes.',
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: CourseOverviewScreen.gap),
          CourseReviewerRow(
            key: ValueKey('course-reviewer-${items[i].id}'),
            material: items[i],
            onTap: () => context.push(Routes.reader(items[i].id)),
          ),
        ],
      ],
    );
  }
}
