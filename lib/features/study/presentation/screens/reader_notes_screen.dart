import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/reader.dart';
import '../../../../data/providers.dart';
import '../../application/reader_pages_providers.dart';

/// A reviewer's notes (GAP-30, `/study/reader/:materialId/notes`, no
/// frame): the explanations kept with "Save to notes" in "Explain simply"
/// (91), newest first.
///
/// A status page: a Sage card with the reviewer's title and how many notes
/// it has, then a card per note: the sentence it explains (C1 Grey-500, in
/// quotes) over the explanation (B3) and "Taglish · Dec 22" with a delete
/// button. None yet shows an [EmptyState]; a failed load an [ErrorState]
/// with a retry; a failed delete an alert. Back pops, or goes to the
/// reviewer on a deep link.
class ReaderNotesScreen extends ConsumerStatefulWidget {
  const ReaderNotesScreen({super.key, required this.materialId});

  final String materialId;

  static const title = 'Notes';
  static const eyebrow = 'YOUR NOTES';
  static const emptyTitle = 'No notes yet';
  static const emptyMessage =
      'In the reviewer, pick a sentence, tap Explain simply, then Save to '
      'notes to keep the explanation here.';
  static const deleteLabel = 'Delete note';
  static const deleteFailed = "That note wasn't deleted. Try again.";

  /// "3 saved explanations".
  static String countOf(int count) => countNoun(count, 'saved explanation');

  /// "Taglish · Dec 22".
  static String metaOf(SavedNote note) =>
      '${note.language.label} · ${monthDay(note.savedAt)}';

  static Key deleteKeyOf(String noteId) => ValueKey('note-delete-$noteId');

  @override
  ConsumerState<ReaderNotesScreen> createState() => _ReaderNotesState();
}

class _ReaderNotesState extends ConsumerState<ReaderNotesScreen> {
  bool _deleteFailed = false;

  Future<void> _delete(SavedNote note) async {
    setState(() => _deleteFailed = false);
    try {
      await ref.read(readerRepositoryProvider).deleteNote(note.id);
      ref.invalidate(readerNotesProvider(widget.materialId));
    } on Object {
      if (mounted) setState(() => _deleteFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(readerNotesProvider(widget.materialId));
    final value = view.value;
    final List<Widget> children;
    if (value != null) {
      children = [
        if (_deleteFailed)
          AppAlert(
            title: ReaderNotesScreen.deleteFailed,
            tone: AppAlertTone.error,
            onClose: () => setState(() => _deleteFailed = false),
          ),
        if (value.notes.isEmpty)
          const EmptyState(
            title: ReaderNotesScreen.emptyTitle,
            message: ReaderNotesScreen.emptyMessage,
          )
        else
          for (final note in value.notes)
            _NoteCard(note: note, onDelete: () => _delete(note)),
      ];
    } else if (view.hasError && !view.isLoading) {
      children = [
        ErrorState(
          onRetry: () => ref.invalidate(readerNotesProvider(widget.materialId)),
        ),
      ];
    } else {
      children = const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }
    return StatusScaffold(
      title: ReaderNotesScreen.title,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.reader(widget.materialId));
        }
      },
      card: AppStatusCard(
        eyebrow: ReaderNotesScreen.eyebrow,
        title: value?.material.title ?? ReaderNotesScreen.title,
        body: value == null
            ? null
            : ReaderNotesScreen.countOf(value.notes.length),
        icon: AppIcons.notebookPen,
      ),
      children: children,
    );
  }
}

/// A kept explanation: Grey-50, radius 16, padding 12.
class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.onDelete});

  final SavedNote note;
  final VoidCallback onDelete;

  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '“${note.sentence}”',
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              note.text,
              style: AppTypography.b3.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    ReaderNotesScreen.metaOf(note),
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: ReaderNotesScreen.deleteLabel,
                  onTap: onDelete,
                  child: GestureDetector(
                    key: ReaderNotesScreen.deleteKeyOf(note.id),
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: onDelete,
                    child: AppTapTarget(
                      child: Icon(
                        AppIcons.trash2,
                        size: _iconSize,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
