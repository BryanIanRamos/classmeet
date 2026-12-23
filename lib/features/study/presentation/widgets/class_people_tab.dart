import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../data/models/classroom.dart';
import '../../application/class_people_controller.dart';
import 'class_member_row.dart';

/// A class's People tab (CF6), under [top] (the tab bar): "Teacher" and the
/// teacher, "Classmates (38)" with "Search", one [ClassMemberRow] per
/// classmate listed ("Add friend" sends a request and turns into
/// "Requested"), then the privacy note. Everything 12 apart.
///
/// "Search" shows a field that keeps the classmates whose name contains it
/// ("Cancel" hides and clears it); a failed request shows an error notice.
/// Both, and a class without classmates, are provisional (GAP-63). The
/// note drops the design's "(5.5b)", a spec reference.
class ClassPeopleTab extends ConsumerStatefulWidget {
  const ClassPeopleTab({super.key, required this.classId, required this.top});

  final String classId;
  final Widget top;

  static const teacherLabel = 'Teacher';
  static const searchLabel = 'Search';
  static const cancelLabel = 'Cancel';
  static const searchHint = 'Search classmates';
  static const privacyNote =
      'Classmates see names only. Your quiz scores go to the teacher, not to '
      'classmates. A class ranking shows only if the teacher turns it on and '
      'you opt in.';

  /// "Classmates (38)".
  static String classmatesLabelOf(ClassRoster roster) =>
      'Classmates (${roster.classmateCount})';

  /// No classmates yet (GAP-63).
  static const emptyTitle = 'No classmates yet';
  static const emptyMessage = 'Classmates show up here as they join.';

  /// A search that finds nobody (GAP-63).
  static const noMatchTitle = 'No classmates match';

  /// A request that failed (GAP-63).
  static const failedTitle = "Couldn't send the request";
  static const failedMessage = 'Check your connection and try again.';

  @override
  ConsumerState<ClassPeopleTab> createState() => _ClassPeopleTabState();
}

class _ClassPeopleTabState extends ConsumerState<ClassPeopleTab> {
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.sm;
  static const _notePadding = 14.0;

  final _search = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    if (!_searching) {
      _search.clear();
      _query = '';
    }
  });

  @override
  Widget build(BuildContext context) {
    final provider = classRosterProvider(widget.classId);
    final roster = ref.watch(provider);
    final data = roster.value;
    final List<Widget> content;
    if (data == null) {
      content = [
        if (roster.hasError && !roster.isLoading)
          ErrorState(onRetry: () => ref.invalidate(provider))
        else
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: AppLoader()),
          ),
      ];
    } else {
      content = _people(context, data);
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

  List<Widget> _people(BuildContext context, ClassRoster roster) {
    final colors = context.colors;
    final requestsProvider = friendRequestsControllerProvider(widget.classId);
    final requests = ref.watch(requestsProvider);
    final controller = ref.read(requestsProvider.notifier);
    final label = AppTypography.b4.copyWith(
      color: colors.textSecondary,
      fontWeight: FontWeight.w600,
    );
    final needle = _query.trim().toLowerCase();
    final shown = [
      for (final m in roster.classmates)
        if (needle.isEmpty || m.name.toLowerCase().contains(needle)) m,
    ];
    return [
      Text(ClassPeopleTab.teacherLabel, style: label),
      ClassMemberRow(member: roster.teacher),
      Row(
        children: [
          Expanded(
            child: Text(ClassPeopleTab.classmatesLabelOf(roster), style: label),
          ),
          if (roster.classmates.isNotEmpty)
            // Its own node, the touch target grown to 48 (13.3).
            AppTapTarget(
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleSearch,
                  child: Text(
                    _searching
                        ? ClassPeopleTab.cancelLabel
                        : ClassPeopleTab.searchLabel,
                    style: AppTypography.c2.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      if (_searching)
        AppTextField(
          controller: _search,
          placeholder: ClassPeopleTab.searchHint,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value),
        ),
      if (requests.failed)
        AppAlert(
          title: ClassPeopleTab.failedTitle,
          message: ClassPeopleTab.failedMessage,
          tone: AppAlertTone.error,
          onClose: controller.dismissFailure,
        ),
      if (roster.classmates.isEmpty)
        const EmptyState(
          title: ClassPeopleTab.emptyTitle,
          message: ClassPeopleTab.emptyMessage,
        )
      else if (shown.isEmpty)
        const EmptyState(title: ClassPeopleTab.noMatchTitle),
      for (final m in shown)
        ClassMemberRow(
          key: ValueKey('class-member-${m.id}'),
          member: m,
          friendship: requests.friendshipOf(m),
          onAddFriend: requests.sending.contains(m.id)
              ? null
              : () => controller.request(m.id),
        ),
      Container(
        padding: const EdgeInsets.all(_notePadding),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Text(
          ClassPeopleTab.privacyNote,
          style: AppTypography.c1.copyWith(color: colors.textSecondary),
        ),
      ),
    ];
  }
}
