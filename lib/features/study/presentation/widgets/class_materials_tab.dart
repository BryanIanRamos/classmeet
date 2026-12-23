import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../data/models/classroom.dart';
import '../../application/class_page_providers.dart';
import 'class_material_row.dart';

/// A class's Materials tab (CF3), under [top] (the tab bar): "Search class
/// materials", the materials by week ("Week 6 · Normalization", newest
/// first), then "Download Weeks 5–6 for offline" (→ Downloads, 90) and
/// "Materials stay in sync with your teacher…" pinned at the bottom.
///
/// A material with a reader page opens it; a reviewer is a card with
/// "Read" (→ the reader), "AI Explain" (→ its step-by-step explanation,
/// CS11) and "Flashcards" (→ Flashcards, CS6), off without a reader page; a
/// practice set plays its quiz (AQ1). CF3 links none of these (GAP-62).
/// The search keeps the materials whose title or week topic contains it.
/// No materials, and a search that finds none, are provisional (GAP-62).
///
/// Under the materials, "Course overview" opens frame 85 for the class (the
/// student's reviewers, quizzes and sets for it; D-27, D-46). It shows in
/// every state, so the overview is reachable even while the list fails.
class ClassMaterialsTab extends ConsumerStatefulWidget {
  const ClassMaterialsTab({
    super.key,
    required this.classId,
    required this.top,
  });

  final String classId;
  final Widget top;

  static const searchHint = 'Search class materials';
  static const syncNote =
      'Materials stay in sync with your teacher. Save a copy to add your own '
      'notes.';
  static const readLabel = 'Read';
  static const explainLabel = 'AI Explain';
  static const flashcardsLabel = 'Flashcards';

  /// The row that opens the course overview (85).
  static const overviewKey = ValueKey('class-course-overview');
  static const overviewTitle = 'Course overview';
  static const overviewCaption = 'Your reviewers, quizzes and sets for it';

  /// No materials (GAP-62).
  static const emptyTitle = 'No materials yet';
  static const emptyMessage =
      'What your teacher shares shows up here, week by week.';

  /// A search that finds nothing (GAP-62).
  static const noMatchTitle = 'No materials match';
  static const noMatchMessage = 'Try another word.';

  @override
  ConsumerState<ClassMaterialsTab> createState() => _ClassMaterialsTabState();
}

class _ClassMaterialsTabState extends ConsumerState<ClassMaterialsTab> {
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;

  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// A row's tap: none for a reviewer (its actions open it).
  VoidCallback? _openOf(ClassMaterial m) {
    if (m.kind == ClassMaterialKind.reviewer) return null;
    if (m.kind == ClassMaterialKind.practiceSet) {
      final quizId = m.quizId;
      return quizId == null
          ? null
          : () => context.push(Routes.assignedQuiz(quizId));
    }
    final id = m.studyMaterialId;
    return id == null ? null : () => context.push(Routes.reader(id));
  }

  List<Widget> _actionsOf(ClassMaterial m) {
    if (m.kind != ClassMaterialKind.reviewer) return const [];
    final id = m.studyMaterialId;
    return [
      AppButton(
        label: ClassMaterialsTab.readLabel,
        size: AppButtonSize.small,
        onPressed: id == null ? null : () => context.push(Routes.reader(id)),
      ),
      AppButton(
        label: ClassMaterialsTab.explainLabel,
        size: AppButtonSize.small,
        style: AppButtonStyle.outline,
        tone: AppButtonTone.neutral,
        onPressed: id == null
            ? null
            : () => context.push(Routes.readerExample(id)),
      ),
      AppButton(
        label: ClassMaterialsTab.flashcardsLabel,
        size: AppButtonSize.small,
        style: AppButtonStyle.outline,
        tone: AppButtonTone.neutral,
        onPressed: id == null
            ? null
            : () => context.push(Routes.studyTool('flashcards')),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final provider = classMaterialsProvider(widget.classId);
    final materials = ref.watch(provider);
    final data = materials.value;
    final List<Widget> content;
    String? download;
    if (data == null) {
      content = [
        if (materials.hasError && !materials.isLoading)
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
          title: ClassMaterialsTab.emptyTitle,
          message: ClassMaterialsTab.emptyMessage,
        ),
      ];
    } else {
      download = downloadLabelOf(data);
      content = [
        AppTextField(
          controller: _search,
          placeholder: ClassMaterialsTab.searchHint,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value),
        ),
        ..._weeks(context, classWeeksOf(data, query: _query)),
      ];
    }
    final colors = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final children = [
      widget.top,
      ...content,
      AppInfoRow(
        key: ClassMaterialsTab.overviewKey,
        title: ClassMaterialsTab.overviewTitle,
        caption: ClassMaterialsTab.overviewCaption,
        onTap: () => context.push(Routes.course(widget.classId)),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: download == null
                ? _padding.copyWith(bottom: _padding.bottom + bottomInset)
                : _padding,
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const SizedBox(height: _gap),
                child,
              ],
            ],
          ),
        ),
        if (download != null)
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
                  label: download,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: () => context.push(Routes.downloads),
                ),
                const SizedBox(height: _gap),
                Text(
                  ClassMaterialsTab.syncNote,
                  textAlign: TextAlign.center,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _weeks(BuildContext context, List<ClassWeek> weeks) {
    if (weeks.isEmpty) {
      return const [
        EmptyState(
          title: ClassMaterialsTab.noMatchTitle,
          message: ClassMaterialsTab.noMatchMessage,
        ),
      ];
    }
    final heading = AppTypography.b3Bold.copyWith(
      color: context.colors.textPrimary,
    );
    return [
      for (final week in weeks) ...[
        Text('Week ${week.week} · ${week.topic}', style: heading),
        for (final m in week.materials)
          ClassMaterialRow(
            key: ValueKey('class-material-${m.id}'),
            material: m,
            onTap: _openOf(m),
            actions: _actionsOf(m),
          ),
      ],
    ];
  }
}
