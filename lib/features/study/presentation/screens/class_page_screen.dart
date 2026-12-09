import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/classroom.dart';
import '../../../../data/models/study_class.dart';
import '../../application/class_page_providers.dart';
import '../../application/classes_providers.dart';
import '../widgets/class_due_card.dart';
import '../widgets/class_materials_tab.dart';
import '../widgets/class_page_header.dart';
import '../widgets/class_people_tab.dart';
import '../widgets/class_post_card.dart';
import '../widgets/class_quizzes_tab.dart';
import '../widgets/class_tab_bar.dart';

/// A class's page (v2 CF2–CF6, `/study/class/:classId?tab=`): what a My
/// Classes (93) row opens (D-27), and "You're in"'s "My Classes" row (CS3).
///
/// The bar reads the class code; under it the tab bar Stream · Materials ·
/// Quizzes · People ([ClassTabBar]) and the selected tab; on Stream the
/// class header ([ClassPageHeader]) comes first, as CF2 draws it (CF3, CF4
/// and CF6 start at the tabs). Tapping a tab replaces the page's URL, so the
/// tab survives a rebuild and the page under stays. Back returns to My
/// Classes (or the page that opened it, such as Search).
///
/// Materials (CF3) is [ClassMaterialsTab], Quizzes (CF4) [ClassQuizzesTab],
/// People (CF6) [ClassPeopleTab].
///
/// Stream (CF2): the quiz due tonight ([ClassDueCard], "Start quiz" → its
/// page, CF5), the teacher's posts ([ClassPostCard]: an attachment opens
/// in the reader, or on Materials when it has no reader page; "Review
/// missed items" opens the Mistake Bank, 127), then "Only the teacher
/// posts in this class." A class without posts says so (GAP-60).
/// Content padded 20/16 with 12 between the blocks, as drawn.
class ClassPageScreen extends ConsumerWidget {
  const ClassPageScreen({super.key, required this.classId, this.tab});

  final String classId;

  /// The `tab` query parameter ([ClassTab.name]).
  final String? tab;

  static const footer = 'Only the teacher posts in this class.';

  /// A stream without posts. Provisional (GAP-60).
  static const emptyStreamTitle = 'No posts yet';
  static const emptyStreamMessage =
      "Your teacher's announcements show up here.";

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  void _back(BuildContext context) {
    final router = GoRouter.of(context);
    // Under it is Study (a deep link, or My Classes): land on My Classes.
    if (!context.canPop() || pageUnderIs(router, Routes.study)) {
      context.go(Routes.studyClasses);
    } else {
      context.pop();
    }
  }

  void _select(BuildContext context, ClassTab tab) => context.replace(
    Routes.classPage(classId, tab: tab == ClassTab.stream ? null : tab.name),
  );

  /// An attached material: its reader page, or the Materials tab when it
  /// has none (CF2 links the attachment nowhere; the post says "in
  /// Materials").
  void _openMaterial(BuildContext context, ClassMaterial material) {
    if (material.studyMaterialId case final id?) {
      context.push(Routes.reader(id));
    } else {
      _select(context, ClassTab.materials);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final studyClass = ref.watch(courseProvider(classId));
    final found = studyClass.value;
    final Widget body;
    if (found != null) {
      body = _page(context, ref, found);
    } else if (studyClass.hasError && !studyClass.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: _padding,
          child: ErrorState(
            onRetry: () => ref.invalidate(courseProvider(classId)),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(
              title: found?.code ?? '',
              onBack: () => _back(context),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context, WidgetRef ref, StudyClass studyClass) {
    final selected = ClassTab.of(tab);
    final tabBar = ClassTabBar(
      tabs: ClassTab.values,
      labelOf: (t) => t.label,
      selected: selected,
      onSelected: (t) {
        if (t != selected) _select(context, t);
      },
    );
    return switch (selected) {
      ClassTab.stream => _list(context, [
        ClassPageHeader(studyClass: studyClass),
        tabBar,
        ..._stream(context, ref),
      ]),
      ClassTab.materials => ClassMaterialsTab(classId: classId, top: tabBar),
      ClassTab.quizzes => ClassQuizzesTab(classId: classId, top: tabBar),
      ClassTab.people => ClassPeopleTab(classId: classId, top: tabBar),
    };
  }

  /// [blocks] in a scrolling column, padded 20/16, 12 apart.
  Widget _list(BuildContext context, List<Widget> blocks) {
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

  List<Widget> _stream(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(classStreamProvider(classId));
    final data = stream.value;
    if (data == null) {
      if (stream.hasError && !stream.isLoading) {
        return [
          ErrorState(
            onRetry: () => ref.invalidate(classStreamProvider(classId)),
          ),
        ];
      }
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final blocks = <Widget>[
      if (data.dueTonight case final quiz?)
        ClassDueCard(
          quiz: quiz,
          onStart: () => context.push(Routes.classQuiz(classId, quiz.id)),
        ),
      for (final post in data.posts)
        ClassPostCard(
          post: post,
          now: now,
          attachment: data.attachments[post.materialId],
          onAttachment: () {
            if (data.attachments[post.materialId] case final material?) {
              _openMaterial(context, material);
            }
          },
          onReviewMissed: () => context.push(Routes.mistakeBank),
        ),
      if (data.posts.isEmpty)
        const EmptyState(title: emptyStreamTitle, message: emptyStreamMessage),
      Text(
        footer,
        textAlign: TextAlign.center,
        style: AppTypography.c1.copyWith(color: colors.textSecondary),
      ),
    ];
    return blocks;
  }
}
