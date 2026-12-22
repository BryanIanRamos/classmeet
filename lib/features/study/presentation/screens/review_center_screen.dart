import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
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
/// Only Programs is designed; the other tabs say "Coming soon". A program
/// row opens its modules and "View coverage" what the mock exam covers
/// (GAP-77). "Set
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

  /// The body of a tab not designed yet.
  static const laterTitle = 'Coming soon';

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
      if (_tab == ReviewCenterTab.programs)
        ..._programs(center)
      else
        const EmptyState(title: ReviewCenterScreen.laterTitle),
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

  List<Widget> _programs(ReviewCenter center) {
    final exam = center.nextMockExam;
    final reminderProvider = mockExamReminderControllerProvider(center.id);
    final reminder = ref.watch(reminderProvider);
    final controller = ref.read(reminderProvider.notifier);
    return [
      for (final program in center.programs)
        ReviewProgramRow(
          key: ReviewCenterScreen.programKeyOf(program.id),
          program: program,
          onTap: () =>
              context.push(Routes.reviewProgram(center.id, program.id)),
        ),
      if (exam != null) ...[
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
      ],
    ];
  }
}
