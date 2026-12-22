import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/review_center.dart';
import '../../application/review_center_providers.dart';
import '../widgets/class_tab_bar.dart';
import '../widgets/review_center_header.dart';
import '../widgets/review_mock_exam_card.dart';
import '../widgets/review_program_row.dart';

/// A board-exam review center (CF7 5567:6829, "Review center"): the header
/// and its three tiles, the tabs Programs · Schedule · Mock exams · News,
/// and on Programs the program rows and the next mock exam.
///
/// Only Programs is designed. A program row opens its modules and "View
/// coverage" what the mock exam covers; Schedule lists the weekly classes
/// (Monday first, a row opens its program), Mock exams the next one's card
/// over the scores so far, and News the announcements (GAP-77). "Set
/// reminder" saves the reminder in the repository and reads "Reminder set"
/// (INC-106). The design has no entry; My Classes lists the student's
/// review centers (INC-50).
///
/// Padded 20/16, 12 between the parts; a loader while the center loads, an
/// [ErrorState] with retry if that fails. Back pops, or lands on My Classes
/// from a deep link.
class ReviewCenterScreen extends ConsumerStatefulWidget {
  const ReviewCenterScreen({super.key, required this.centerId});

  final String centerId;

  static const title = 'Review center';

  /// Tabs with nothing in them (GAP-77).
  static const noSessionsTitle = 'No classes scheduled';
  static const noResultsTitle = 'No mock exams taken yet';
  static const noNewsTitle = 'No news yet';

  /// "2 of 6 mock exams taken".
  static String takenOf(ReviewCenter c) =>
      '${c.mockExamsTaken} of ${c.mockExamsTotal} mock exams taken';

  /// "Sat · 1:00–4:00 PM".
  static String sessionTitleOf(ReviewSession s) {
    final day = DateTime(2026, 1, 4 + s.weekday); // Jan 5, 2026 is a Monday.
    final start = DateTime(day.year, day.month, day.day, s.startHour);
    final end = start.add(Duration(hours: s.hours));
    final from = clockTime(start);
    final to = clockTime(end);
    // "1:00–4:00 PM" when both are in the afternoon (or both morning).
    final sameHalf = (start.hour < 12) == (end.hour < 12);
    return '${weekdayShort(day)} · '
        '${sameHalf ? from.substring(0, from.length - 3) : from}–$to';
  }

  /// "FAR · Financial Accounting · Room 204, Butuan campus".
  static String sessionLineOf(ReviewSession s, ReviewCenter c) {
    final program = c.programs.where((p) => p.id == s.programId).firstOrNull;
    return [
      if (program != null) ReviewProgramRow.titleOf(program),
      s.place,
    ].join(' · ');
  }

  /// "Mock board exam 1 · 58%".
  static String resultTitleOf(ReviewMockResult r) =>
      '${r.title} · ${(r.score * 100).round()}%';

  /// "Nov 24 · 58 of 100 right".
  static String resultLineOf(ReviewMockResult r) =>
      '${monthDay(r.takenOn)} · ${r.correct} of ${r.itemCount} right';

  /// "Dec 20 · Bring a valid ID…".
  static String newsLineOf(ReviewNews n) =>
      '${monthDay(n.postedOn)} · ${n.body}';

  /// A reminder change that failed.
  static const reminderFailedTitle = "Couldn't save the reminder";
  static const reminderFailedMessage = 'Check your connection and try again.';

  /// The row of the program [programId].
  static ValueKey<String> programKeyOf(String programId) =>
      ValueKey('review-program-$programId');

  @override
  ConsumerState<ReviewCenterScreen> createState() => _ReviewCenterScreenState();
}

class _ReviewCenterScreenState extends ConsumerState<ReviewCenterScreen> {
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  ReviewCenterTab _tab = ReviewCenterTab.programs;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyClasses);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = reviewCenterProvider(widget.centerId);
    final view = ref.watch(provider);
    final center = view.value;
    final Widget body;
    if (center != null) {
      body = _center(center);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: _padding,
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Material(
      color: context.colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: ReviewCenterScreen.title, onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _center(ReviewCenter center) {
    final now = ref.watch(clockProvider)();
    final blocks = <Widget>[
      ReviewCenterHeader(center: center, now: now),
      ClassTabBar(
        tabs: ReviewCenterTab.values,
        labelOf: (t) => t.label,
        selected: _tab,
        onSelected: (t) => setState(() => _tab = t),
      ),
      ...switch (_tab) {
        ReviewCenterTab.programs => _programs(center),
        ReviewCenterTab.schedule => _schedule(center),
        ReviewCenterTab.mockExams => _mockExams(center),
        ReviewCenterTab.news => _news(center),
      },
    ];
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ListView(
      padding: _padding.copyWith(bottom: _padding.bottom + bottomInset),
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          block,
        ],
      ],
    );
  }

  /// The weekly classes, Monday first.
  List<Widget> _schedule(ReviewCenter center) {
    if (center.sessions.isEmpty) {
      return const [EmptyState(title: ReviewCenterScreen.noSessionsTitle)];
    }
    final sessions = [...center.sessions]
      ..sort((a, b) {
        final byDay = a.weekday.compareTo(b.weekday);
        return byDay != 0 ? byDay : a.startHour.compareTo(b.startHour);
      });
    return [
      for (final s in sessions)
        AppInfoRow(
          title: ReviewCenterScreen.sessionTitleOf(s),
          caption: ReviewCenterScreen.sessionLineOf(s, center),
          onTap: () =>
              context.push(Routes.reviewProgram(center.id, s.programId)),
        ),
    ];
  }

  /// "2 of 6 mock exams taken", the next one, and the scores so far.
  List<Widget> _mockExams(ReviewCenter center) {
    final exam = center.nextMockExam;
    return [
      Text(
        ReviewCenterScreen.takenOf(center),
        style: AppTypography.c1.copyWith(color: context.colors.textSecondary),
      ),
      if (exam != null) ..._examCard(center, exam),
      if (center.mockResults.isEmpty)
        const EmptyState(title: ReviewCenterScreen.noResultsTitle)
      else
        for (final r in center.mockResults)
          AppInfoRow(
            title: ReviewCenterScreen.resultTitleOf(r),
            caption: ReviewCenterScreen.resultLineOf(r),
          ),
    ];
  }

  List<Widget> _news(ReviewCenter center) => [
    if (center.news.isEmpty)
      const EmptyState(title: ReviewCenterScreen.noNewsTitle)
    else
      for (final n in center.news)
        AppInfoRow(title: n.title, caption: ReviewCenterScreen.newsLineOf(n)),
  ];

  /// The next mock exam's card with its reminder, and a failed reminder's
  /// alert over it.
  List<Widget> _examCard(ReviewCenter center, ReviewMockExam exam) {
    final reminderProvider = mockExamReminderControllerProvider(center.id);
    final reminder = ref.watch(reminderProvider);
    final controller = ref.read(reminderProvider.notifier);
    return [
      if (reminder.failed)
        AppAlert(
          title: ReviewCenterScreen.reminderFailedTitle,
          message: ReviewCenterScreen.reminderFailedMessage,
          tone: AppAlertTone.error,
          onClose: controller.dismissFailure,
        ),
      ReviewMockExamCard(
        exam: exam,
        reminderSet: reminder.isSet(exam),
        onReminder: reminder.saving
            ? null
            : () => controller.set(exam, on: !reminder.isSet(exam)),
        onViewCoverage: () =>
            context.push(Routes.reviewCenterCoverage(center.id)),
      ),
    ];
  }

  List<Widget> _programs(ReviewCenter center) {
    final exam = center.nextMockExam;
    return [
      for (final program in center.programs)
        ReviewProgramRow(
          key: ReviewCenterScreen.programKeyOf(program.id),
          program: program,
          onTap: () =>
              context.push(Routes.reviewProgram(center.id, program.id)),
        ),
      if (exam != null) ..._examCard(center, exam),
    ];
  }
}
