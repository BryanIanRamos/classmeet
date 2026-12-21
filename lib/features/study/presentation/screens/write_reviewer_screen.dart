import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/reviewer_draft.dart';
import '../../../../data/models/styled_text.dart';
import '../../../create/presentation/widgets/manual_quiz_field_row.dart';
import '../../application/add_reviewer_controller.dart';
import '../../application/reviewer_editor_controller.dart';
import '../widgets/add_reviewer_save_to.dart';
import '../widgets/reviewer_section_actions_sheet.dart';

/// Write a reviewer (D-41, no frame, INC-114; `/study/write`), and edit the
/// student's written reviewer (`/study/reader/:id/edit`, from the reader's
/// Edit). Opened from the Create sheet and screen ("Manual reviewer") and
/// from Add reviewer's "Paste text" tile.
///
/// A status page like the manual quiz editor (CP1): a Sage card ("WRITE
/// YOUR OWN", "New reviewer" or "Edit reviewer", how it works, the
/// notebook pen), the "Reviewer title" field, "Save to" (the class picker of
/// Add reviewer, 86), then the sections: "Section 1" with a "more" button
/// (move, remove), a "Heading" field and a "Notes" field that takes line
/// breaks (a blank line starts a paragraph). "Add section" adds an empty one
/// (up to [ReviewerDraft.maxSections]). "Save reviewer" ("Save changes" when
/// editing) is pinned at the bottom and waits for a title, a class and some
/// notes; a line under the sections says so.
///
/// A new reviewer opens in the reader in the editor's place; an edited one
/// returns to its reader, reloaded. A failed save shows a notice over the
/// fields. Back drops what was written. The page loads under a loader; a
/// failed load (or a reviewer not written by the student) shows an
/// [ErrorState] with a retry.
class WriteReviewerScreen extends ConsumerStatefulWidget {
  const WriteReviewerScreen({super.key, this.materialId});

  /// The written reviewer being edited; null for a new one.
  final String? materialId;

  static const title = 'Write a reviewer';
  static const editTitle = 'Edit reviewer';
  static const eyebrow = 'WRITE YOUR OWN';
  static const heading = 'New reviewer';
  static const body =
      'Type or paste your notes. Give each section a heading; a blank line '
      'starts a new paragraph.';
  static const titleLabel = 'Reviewer title';
  static const titleHint = 'Name your reviewer';
  static const headingLabel = 'Heading';
  static const headingHint = 'Input devices';
  static const notesLabel = 'Notes';
  static const notesHint = 'Type or paste your notes here';
  static const addSectionLabel = 'Add section';
  static const saveLabel = 'Save reviewer';
  static const saveChangesLabel = 'Save changes';

  /// How many lines the notes field shows at least.
  static const notesMinLines = 4;

  /// "Section 2".
  static String sectionLabelOf(int number) => 'Section $number';

  /// "Actions for section 2", read by screen readers on the more button.
  static String moreLabelOf(int number) => 'Actions for section $number';

  /// Under the sections while it cannot be saved. Provisional.
  static const unfinishedNote =
      'Add a title, choose a class and write some notes to save it.';

  /// Under the sections when they are full.
  static const fullNote =
      'A reviewer holds up to ${ReviewerDraft.maxSections} sections.';

  static const saveFailedTitle = "Couldn't save your reviewer";
  static const saveFailedMessage = 'Check your connection and try again.';

  static const titleKey = ValueKey('reviewer-title');
  static const addSectionKey = ValueKey('reviewer-add-section');
  static ValueKey<String> headingKeyOf(int index) =>
      ValueKey('reviewer-heading-$index');
  static ValueKey<String> notesKeyOf(int index) =>
      ValueKey('reviewer-notes-$index');

  @override
  ConsumerState<WriteReviewerScreen> createState() =>
      _WriteReviewerScreenState();
}

/// The text fields of one section; [id] keeps them with their section when
/// sections move.
final class _SectionFields {
  _SectionFields(this.id, ReviewerSectionDraft section)
    : heading = TextEditingController(text: section.heading),
      notes = TextEditingController(text: section.notes.first.text);

  final int id;
  final TextEditingController heading;
  final TextEditingController notes;

  void dispose() {
    heading.dispose();
    notes.dispose();
  }
}

class _WriteReviewerScreenState extends ConsumerState<WriteReviewerScreen> {
  /// Set once the reviewer is loaded.
  TextEditingController? _title;
  List<_SectionFields>? _sections;
  var _nextId = 0;

  ReviewerEditorController get _controller =>
      ref.read(reviewerEditorControllerProvider(widget.materialId).notifier);

  @override
  void dispose() {
    _title?.dispose();
    for (final s in _sections ?? const <_SectionFields>[]) {
      s.dispose();
    }
    super.dispose();
  }

  _SectionFields _fieldsOf(ReviewerSectionDraft section) =>
      _SectionFields(_nextId++, section);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else if (widget.materialId case final id?) {
      context.go(Routes.reader(id));
    } else {
      context.go(Routes.study);
    }
  }

  Future<void> _joinClass() async {
    await context.push<void>(Routes.joinClass);
    if (!mounted) return;
    // The page starts again with the new classes: fields included.
    ref.invalidate(reviewerEditorControllerProvider(widget.materialId));
    _title?.dispose();
    for (final s in _sections ?? const <_SectionFields>[]) {
      s.dispose();
    }
    setState(() {
      _title = null;
      _sections = null;
    });
  }

  void _addSection() {
    if (_controller.addSection() == null) return;
    setState(() => _sections!.add(_fieldsOf(const ReviewerSectionDraft())));
  }

  Future<void> _more(int index) async {
    FocusScope.of(context).unfocus();
    final sections = _sections!;
    final action = await showReviewerSectionActions(
      context,
      number: index + 1,
      canMoveUp: index > 0,
      canMoveDown: index < sections.length - 1,
    );
    if (!mounted || action == null) return;
    setState(() {
      switch (action) {
        case ReviewerSectionAction.moveUp:
          _controller.moveSection(index, -1);
          sections.insert(index - 1, sections.removeAt(index));
        case ReviewerSectionAction.moveDown:
          _controller.moveSection(index, 1);
          sections.insert(index + 1, sections.removeAt(index));
        case ReviewerSectionAction.remove:
          _controller.removeSection(index);
          sections.removeAt(index).dispose();
          if (sections.isEmpty) {
            sections.add(_fieldsOf(const ReviewerSectionDraft()));
          }
      }
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final material = await _controller.save();
    if (material == null || !mounted) return;
    if (widget.materialId == null) {
      // The form is done: Back from the reader goes to where this was
      // opened.
      context.pushReplacement(Routes.reader(material.id));
    } else {
      _back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = reviewerEditorControllerProvider(widget.materialId);
    final async = ref.watch(provider);
    final editing = widget.materialId != null;
    final pageTitle = editing
        ? WriteReviewerScreen.editTitle
        : WriteReviewerScreen.title;

    final state = async.value;
    if (state == null) {
      return StatusScaffold(
        title: pageTitle,
        onBack: _back,
        card: async.hasError && !async.isLoading
            ? ErrorState(onRetry: () => ref.invalidate(provider))
            : const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: AppLoader()),
              ),
      );
    }
    final draft = state.draft;
    final title = _title ??= TextEditingController(text: draft.title);
    final sections = _sections ??= [
      for (final s in draft.sections) _fieldsOf(s),
    ];
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: StatusScaffold(
        title: pageTitle,
        onBack: _back,
        card: AppStatusCard(
          eyebrow: WriteReviewerScreen.eyebrow,
          title: editing
              ? WriteReviewerScreen.editTitle
              : WriteReviewerScreen.heading,
          body: WriteReviewerScreen.body,
          icon: AppIcons.notebookPen,
        ),
        primaryLabel: editing
            ? WriteReviewerScreen.saveChangesLabel
            : WriteReviewerScreen.saveLabel,
        onPrimary: state.canSave ? _save : null,
        children: [
          if (state.saveFailed)
            const AppAlert(
              tone: AppAlertTone.error,
              title: WriteReviewerScreen.saveFailedTitle,
              message: WriteReviewerScreen.saveFailedMessage,
            ),
          ManualQuizFieldRow(
            key: WriteReviewerScreen.titleKey,
            label: WriteReviewerScreen.titleLabel,
            hint: WriteReviewerScreen.titleHint,
            controller: title,
            onChanged: _controller.setTitle,
            textCapitalization: TextCapitalization.words,
          ),
          AddReviewerSaveTo(
            status: ClassesStatus.ready,
            classes: state.classes,
            selectedId: draft.classId,
            onSelected: _controller.selectClass,
            onRetry: () => ref.invalidate(provider),
            onJoin: _joinClass,
          ),
          for (final (i, fields) in sections.indexed)
            _Section(
              key: ValueKey(fields.id),
              index: i,
              fields: fields,
              onHeading: (text) => _controller.setHeading(i, text),
              onNotes: (text) => _controller.setNotes(i, 0, StyledText(text)),
              onMore: () => _more(i),
            ),
          AppButton(
            key: WriteReviewerScreen.addSectionKey,
            label: WriteReviewerScreen.addSectionLabel,
            leadingIcon: AppIcons.plus,
            onPressed: state.canAddSection ? _addSection : null,
            size: AppButtonSize.medium,
            style: AppButtonStyle.outline,
            expand: true,
          ),
          if (!state.canAddSection)
            const _Note(WriteReviewerScreen.fullNote)
          else if (!draft.isComplete)
            const _Note(WriteReviewerScreen.unfinishedNote),
        ],
      ),
    );
  }
}

/// One section: "Section 2" (S2) with the more button, the heading field
/// and the notes field, 8 apart.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.index,
    required this.fields,
    required this.onHeading,
    required this.onNotes,
    required this.onMore,
  });

  final int index;
  final _SectionFields fields;
  final ValueChanged<String> onHeading;
  final ValueChanged<String> onNotes;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final number = index + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                WriteReviewerScreen.sectionLabelOf(number),
                style: AppTypography.s2.copyWith(
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            AppButton.icon(
              icon: AppIcons.ellipsisVertical,
              semanticLabel: WriteReviewerScreen.moreLabelOf(number),
              onPressed: onMore,
              style: AppButtonStyle.clear,
              tone: AppButtonTone.neutral,
            ),
          ],
        ),
        ManualQuizFieldRow(
          key: WriteReviewerScreen.headingKeyOf(index),
          label: WriteReviewerScreen.headingLabel,
          hint: WriteReviewerScreen.headingHint,
          controller: fields.heading,
          onChanged: onHeading,
        ),
        const SizedBox(height: AppSpacing.xs),
        ManualQuizFieldRow(
          key: WriteReviewerScreen.notesKeyOf(index),
          label: WriteReviewerScreen.notesLabel,
          hint: WriteReviewerScreen.notesHint,
          controller: fields.notes,
          onChanged: onNotes,
          multiline: true,
          minLines: WriteReviewerScreen.notesMinLines,
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTypography.c1.copyWith(color: context.colors.textGrey),
  );
}
