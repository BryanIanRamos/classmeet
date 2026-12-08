import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/classroom.dart';
import '../../../../data/models/study_class.dart';
import '../../../home/presentation/widgets/icon_note_row.dart';
import '../../application/class_page_providers.dart';

/// An assigned class quiz before it starts (v2 CF5,
/// `/study/class/:classId/quiz/:classQuizId`): from "Start quiz" on the
/// class stream's due card (CF2) and the class quizzes (CF4).
///
/// The bar reads the quiz's short name ("Quiz 4"); then a chip ("Graded ·
/// ITE13"), the title, "Prof. Rhea Santos · Due Fri, Dec 11, 11:59 PM",
/// three tiles (items, time limit, attempts), "Set by your teacher" with
/// its rules ([IconNoteRow]), and the note on practice quizzes; "Start
/// quiz" (→ the quiz's run, AQ1) and "You can't pause once you start."
/// (timed quizzes only) are pinned at the bottom.
///
/// CF5 draws a graded, timed quiz. A practice quiz's rules, an untimed or
/// unlimited quiz's tiles ("None", "Unlimited") and a quiz that is done,
/// missed or has nothing to play (Start off) are provisional (GAP-61). The
/// lo-fi kit maps to tokens (INC-86): title H5 (22/700), tile values S1
/// (18/700), radius 16 (drawn 14); content padded 20/16, 14 apart.
class ClassQuizScreen extends ConsumerWidget {
  const ClassQuizScreen({
    super.key,
    required this.classId,
    required this.classQuizId,
  });

  final String classId;
  final String classQuizId;

  static const rulesTitle = 'Set by your teacher';
  static const practiceNote =
      'Practice quizzes work like your own quizzes: the wrong-answer reveal '
      'and student comments stay on.';
  static const startLabel = 'Start quiz';
  static const noPauseNote = "You can't pause once you start.";

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;
  static const _tileGap = 10.0;
  static const _chipPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: AppSpacing.xxs,
  );
  static const _notePadding = 14.0;

  /// "Quiz 4" for "Quiz 4: Normalization"; the title without a colon.
  static String shortTitleOf(ClassQuiz quiz) {
    final colon = quiz.title.indexOf(':');
    return colon < 0 ? quiz.title : quiz.title.substring(0, colon).trim();
  }

  /// "Prof. Santos" for "Prof. Rhea Santos": the title and the last name.
  static String shortTeacherOf(String teacher) {
    final words = teacher.split(' ');
    if (words.length < 3 || !words.first.endsWith('.')) return teacher;
    return '${words.first} ${words.last}';
  }

  /// "Prof. Rhea Santos · Due Fri, Dec 11, 11:59 PM".
  static String metaOf(ClassQuiz quiz, StudyClass studyClass) => [
    studyClass.teacher,
    if (quiz.dueAt case final due?)
      'Due ${weekdayMonthDay(due)}, ${clockTime(due)}',
  ].join(' · ');

  /// The three tiles: value and label.
  static List<(String, String)> tilesOf(ClassQuiz quiz) => [
    (quiz.itemCount?.toString() ?? '–', 'Items'),
    (
      switch (quiz.timeLimit) {
        final limit? => '${limit.inMinutes} min',
        null => 'None',
      },
      'Time limit',
    ),
    (quiz.attempts?.toString() ?? 'Unlimited', 'Attempts'),
  ];

  /// "Set by your teacher": icon, title, caption.
  static List<(IconData, String, String?)> rulesOf(
    ClassQuiz quiz,
    StudyClass studyClass,
  ) {
    final teacher = shortTeacherOf(studyClass.teacher);
    return [
      if (quiz.mode == ClassQuizMode.graded) ...[
        (
          AppIcons.trophy,
          'Counts toward your class standing',
          'Your score goes to $teacher',
        ),
        (
          AppIcons.lockKeyhole,
          'Right answers and comments unlock after the due date',
          "So answers don't spread while the quiz is open",
        ),
      ] else ...[
        (
          AppIcons.trophy,
          "Doesn't count toward your class standing",
          'Practice set by $teacher',
        ),
        (AppIcons.lightbulb, 'Right answers and comments show as you go', null),
      ],
      (AppIcons.shuffle, 'Questions and choices are shuffled', null),
      if (quiz.timeLimit != null)
        (AppIcons.timer, 'The timer keeps running if you leave the app', null),
    ];
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.classPage(classId, tab: ClassTab.quizzes.name));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final provider = classQuizProvider((classId, classQuizId));
    final view = ref.watch(provider);
    final data = view.value;
    final Widget body;
    if (data != null) {
      body = _details(context, data.quiz, data.studyClass);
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
    final quiz = data?.quiz;
    final playable = quiz?.quizId;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(
              title: quiz == null ? '' : shortTitleOf(quiz),
              onBack: () => _back(context),
            ),
            Expanded(child: body),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _padding.left,
                0,
                _padding.right,
                _padding.bottom + bottomInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: startLabel,
                    expand: true,
                    onPressed:
                        playable == null || quiz?.status != ClassQuizStatus.toDo
                        ? null
                        : () => context.push(Routes.assignedQuiz(playable)),
                  ),
                  if (quiz?.timeLimit != null) ...[
                    const SizedBox(height: _gap),
                    Text(
                      noPauseNote,
                      textAlign: TextAlign.center,
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(BuildContext context, ClassQuiz quiz, StudyClass studyClass) {
    final colors = context.colors;
    final secondary = AppTypography.c1.copyWith(color: colors.textSecondary);
    final blocks = <Widget>[
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: _chipPadding,
          decoration: BoxDecoration(
            color: AppColors.grey50,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Text(
            '${quiz.mode.label} · ${studyClass.code}',
            style: secondary.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      Text(
        quiz.title,
        style: AppTypography.h5.copyWith(color: colors.textPrimary),
      ),
      Text(
        metaOf(quiz, studyClass),
        style: AppTypography.b3.copyWith(color: colors.textSecondary),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, (value, label)) in tilesOf(quiz).indexed) ...[
            if (i > 0) const SizedBox(width: _tileGap),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.grey50,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(label, style: secondary),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              rulesTitle,
              style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
            ),
            for (final (icon, title, caption) in rulesOf(quiz, studyClass)) ...[
              const SizedBox(height: AppSpacing.sm),
              IconNoteRow(icon: icon, title: title, caption: caption),
            ],
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.all(_notePadding),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Text(practiceNote, style: secondary),
      ),
    ];
    return ListView(
      padding: _padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          block,
        ],
      ],
    );
  }
}
