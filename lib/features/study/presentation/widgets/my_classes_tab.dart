import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../application/classes_providers.dart';
import 'classes_filter_bar.dart';
import 'classes_header.dart';
import 'classes_row.dart';

/// The My Classes tab of Study (frame 93): the student's classes, the All /
/// New updates chips and "+ Join class". It is only the tab body, under the
/// header and tab bar of the Study screen, and it scrolls.
///
/// The classes come from [classesProvider]: a loader while they load, an
/// [ErrorState] with retry if that fails, and an [EmptyState] with a "Join
/// class" button when there are none. "New updates (N)" counts the classes
/// that have updates and filters the list to them; with none, a short note
/// replaces the list. A row opens its course overview, "+ Join class" opens
/// Join a class.
///
/// The empty state, the note under an empty filter, and the error copy are
/// provisional: the design shows only the list (GAP-21).
class MyClassesTab extends ConsumerStatefulWidget {
  const MyClassesTab({super.key});

  /// Space around the content, and between its parts (spec 93, "Frame 1147":
  /// padding 16, gap 16).
  static const gap = AppSpacing.md;

  @override
  ConsumerState<MyClassesTab> createState() => _MyClassesTabState();
}

class _MyClassesTabState extends ConsumerState<MyClassesTab> {
  ClassesFilter _filter = ClassesFilter.all;

  void _join() => context.push(Routes.joinClass);

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesProvider);
    if (classes.hasError && !classes.isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(MyClassesTab.gap),
          child: ErrorState(onRetry: () => ref.invalidate(classesProvider)),
        ),
      );
    }
    if (!classes.hasValue) return const Center(child: AppLoader());

    final all = classes.requireValue;
    if (all.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(MyClassesTab.gap),
          child: EmptyState(
            title: 'No classes yet',
            message: 'Join a class with the code from your teacher.',
            actionLabel: 'Join class',
            onAction: _join,
          ),
        ),
      );
    }

    final updated = all.where((c) => c.hasNewUpdates).length;
    // Each class keeps its tone when the list is filtered.
    final shown = [
      for (var i = 0; i < all.length; i++)
        if (_filter == ClassesFilter.all || all[i].hasNewUpdates)
          (index: i, studyClass: all[i]),
    ];
    return ListView(
      padding: const EdgeInsets.all(MyClassesTab.gap),
      children: [
        ClassesHeader(onJoin: _join),
        const SizedBox(height: MyClassesTab.gap),
        ClassesFilterBar(
          selected: _filter,
          newUpdates: updated,
          onSelected: (filter) => setState(() => _filter = filter),
        ),
        if (shown.isEmpty)
          const _NoUpdatesNote()
        else
          for (final item in shown) ...[
            const SizedBox(height: MyClassesTab.gap),
            ClassesRow(
              key: ValueKey('classes-row-${item.studyClass.id}'),
              studyClass: item.studyClass,
              tone: ClassTone.at(item.index),
              onTap: () => context.push(Routes.classPage(item.studyClass.id)),
            ),
          ],
      ],
    );
  }
}

/// What the "New updates" filter shows when no class has updates (provisional).
class _NoUpdatesNote extends StatelessWidget {
  const _NoUpdatesNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Text(
        'No new updates right now.',
        textAlign: TextAlign.center,
        style: AppTypography.b3.copyWith(color: context.colors.textSecondary),
      ),
    );
  }
}
