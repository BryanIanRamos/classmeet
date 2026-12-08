import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/classroom.dart';
import '../../application/class_page_providers.dart';
import 'class_quiz_card.dart';

/// A class's Quizzes tab (CF4), under [top] (the tab bar): the chips All ·
/// To do · Done · Missed (8 apart), then one [ClassQuizCard] per quiz, to
/// do soonest first. "Start" and "View details" open the quiz's page (CF5),
/// "Review answers" the Mistake Bank (127), as prototyped.
///
/// No quizzes, and a chip with none, are provisional (GAP-62).
class ClassQuizzesTab extends ConsumerStatefulWidget {
  const ClassQuizzesTab({super.key, required this.classId, required this.top});

  final String classId;
  final Widget top;

  static const allLabel = 'All';

  /// No quizzes at all (GAP-62).
  static const emptyTitle = 'No quizzes yet';
  static const emptyMessage = 'Quizzes your teacher sets show up here.';

  /// A chip without quizzes (GAP-62).
  static String noneTitleOf(ClassQuizStatus status) => switch (status) {
    ClassQuizStatus.toDo => 'Nothing to do',
    ClassQuizStatus.done => 'No quizzes done yet',
    ClassQuizStatus.missed => 'No missed quizzes',
  };

  /// The chip for [status] (All when null).
  static ValueKey<String> chipKeyOf(ClassQuizStatus? status) =>
      ValueKey<String>('class-quiz-chip-${status?.name ?? 'all'}');

  @override
  ConsumerState<ClassQuizzesTab> createState() => _ClassQuizzesTabState();
}

class _ClassQuizzesTabState extends ConsumerState<ClassQuizzesTab> {
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  /// The chip on; null is All.
  ClassQuizStatus? _status;

  Widget _chips() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final (i, status) in <ClassQuizStatus?>[
          null,
          ...ClassQuizStatus.values,
        ].indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          AppChip.choice(
            key: ClassQuizzesTab.chipKeyOf(status),
            label: status?.label ?? ClassQuizzesTab.allLabel,
            selected: _status == status,
            onSelected: (_) => setState(() => _status = status),
          ),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = classQuizzesProvider(widget.classId);
    final quizzes = ref.watch(provider);
    final data = quizzes.value;
    final List<Widget> content;
    if (data == null) {
      content = [
        if (quizzes.hasError && !quizzes.isLoading)
          ErrorState(onRetry: () => ref.invalidate(provider))
        else
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: AppLoader()),
          ),
      ];
    } else if (data.isEmpty) {
      content = const [
        EmptyState(
          title: ClassQuizzesTab.emptyTitle,
          message: ClassQuizzesTab.emptyMessage,
        ),
      ];
    } else {
      final now = ref.watch(clockProvider)();
      final shown = classQuizzesOf(data, _status);
      content = [
        _chips(),
        if (shown.isEmpty)
          EmptyState(title: ClassQuizzesTab.noneTitleOf(_status!)),
        for (final quiz in shown)
          ClassQuizCard(
            key: ValueKey('class-quiz-${quiz.id}'),
            quiz: quiz,
            now: now,
            onOpen: () =>
                context.push(Routes.classQuiz(widget.classId, quiz.id)),
            onReview: () => context.push(Routes.mistakeBank),
          ),
      ];
    }
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final children = [widget.top, ...content];
    return ListView(
      padding: _padding.copyWith(bottom: _padding.bottom + bottomInset),
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          child,
        ],
      ],
    );
  }
}
