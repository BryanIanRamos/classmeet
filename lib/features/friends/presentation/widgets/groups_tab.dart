import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/groups.dart';
import '../../../../data/providers.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/group_providers.dart';
import 'text_entry_sheet.dart';

/// The Friends tab's groups (v2 CF11, `?tab=groups`): "Create group" and
/// "Join with code", then "Your groups" with a row per group (→ its room,
/// CF12).
///
/// Creating or joining opens a one-field sheet (not drawn, GAP-70) and
/// then the group's room; a code nobody uses stays in the sheet with an
/// error. "Try sample code" fills in a group the student is not in yet.
///
/// Lo-fi kit → tokens (INC-97): two Large buttons (48; drawn 50/53) 12
/// apart, "Your groups" a SectionHeader, rows the planner's [PlanRow] with a
/// users glyph (drawn a book), 12 apart.
class GroupsTab extends ConsumerWidget {
  const GroupsTab({super.key});

  static const createLabel = 'Create group';
  static const joinLabel = 'Join with code';
  static const groupsTitle = 'Your groups';
  static const emptyTitle = 'No groups yet';
  static const emptyMessage =
      'Make a group for your study buddies, or join one with its code.';

  static const createTitle = 'Create group';
  static const nameLabel = 'Group name';
  static const namePlaceholder = 'ITE 13 Review Squad';
  static const createAction = 'Create';
  static const createFailed = "Couldn't create the group. Try again.";

  static const joinTitle = 'Join a group';
  static const codeLabel = 'Group code';
  static const codePlaceholder = 'SQUAD-4821';
  static const joinAction = 'Join';
  static const joinFailed = 'No group has this code. Check it and try again.';
  static const sampleLabel = 'Try sample code';

  /// The code "Try sample code" fills in (DS Study Circle).
  static const sampleCode = 'CIRCLE-2026';

  static const _gap = AppSpacing.sm;

  /// The key of a group's row.
  static Key rowKeyOf(String groupId) => ValueKey('group-$groupId');

  Future<void> _create(BuildContext context, WidgetRef ref) => _open(
    context,
    ref,
    TextEntrySheet<StudyGroup>(
      title: createTitle,
      label: nameLabel,
      placeholder: namePlaceholder,
      actionLabel: createAction,
      failedText: createFailed,
      capitalization: TextCapitalization.words,
      submit: ref.read(groupRepositoryProvider).createGroup,
    ),
  );

  Future<void> _join(BuildContext context, WidgetRef ref) => _open(
    context,
    ref,
    TextEntrySheet<StudyGroup>(
      title: joinTitle,
      label: codeLabel,
      placeholder: codePlaceholder,
      actionLabel: joinAction,
      failedText: joinFailed,
      capitalization: TextCapitalization.characters,
      sampleLabel: sampleLabel,
      sampleValue: sampleCode,
      submit: ref.read(groupRepositoryProvider).joinGroup,
    ),
  );

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    TextEntrySheet<StudyGroup> sheet,
  ) async {
    final group = await showAppSheet<StudyGroup>(
      context,
      builder: (_) => sheet,
    );
    if (group == null || !context.mounted) return;
    ref.invalidate(groupsProvider);
    await context.push(Routes.groupRoom(group.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(groupsProvider);
    final List<Widget> rows;
    if (view.value case final groups?) {
      rows = groups.isEmpty
          ? const [EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              const SectionHeader(title: groupsTitle),
              for (final g in groups)
                PlanRow(
                  key: rowKeyOf(g.id),
                  icon: AppIcons.users,
                  title: g.name,
                  subtitle: groupLineOf(g),
                  onTap: () => context.push(Routes.groupRoom(g.id)),
                ),
            ];
    } else if (view.hasError && !view.isLoading) {
      rows = [ErrorState(onRetry: () => ref.invalidate(groupsProvider))];
    } else {
      rows = const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }

    final blocks = <Widget>[
      Row(
        children: [
          Expanded(
            child: AppButton(
              label: createLabel,
              expand: true,
              onPressed: () => _create(context, ref),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppButton(
              label: joinLabel,
              style: AppButtonStyle.outline,
              expand: true,
              onPressed: () => _join(context, ref),
            ),
          ),
        ],
      ),
      ...rows,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          block,
        ],
      ],
    );
  }
}
