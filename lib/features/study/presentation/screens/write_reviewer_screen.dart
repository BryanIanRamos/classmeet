import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/device/note_picker.dart';
import '../../../../data/models/reviewer_draft.dart';
import '../../../../data/models/styled_text.dart';
import '../../../../data/providers.dart';
import '../../../create/presentation/widgets/code_entry_field.dart';
import '../../../create/presentation/widgets/manual_quiz_field_row.dart';
import '../../application/add_reviewer_controller.dart';
import '../../application/reviewer_editor_controller.dart';
import '../widgets/add_reviewer_save_to.dart';
import '../widgets/note_format_bar.dart';
import '../widgets/reviewer_photo.dart';
import '../widgets/reviewer_photo_source_sheet.dart';
import '../widgets/reviewer_section_actions_sheet.dart';
import '../widgets/rich_notes_controller.dart';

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
/// editing) is pinned at the bottom; a line under the sections says what a
/// reviewer needs (a title, a class and some notes).
///
/// Missing fields (INC-116): Save can always be tapped (but not while a
/// save runs). With something missing it saves nothing: the missing fields
/// turn Ember with a line under each ([titleMissing], "Save to"'s
/// [AddReviewerSaveTo.missingText] or its "Join a class first" notice in
/// the error tone, [notesMissing] on the first section's notes), the line
/// under the sections turns Ember, and the page scrolls to the first
/// missing field and puts the cursor in it. Each mark goes as its field is
/// filled.
///
/// Styles and photos (D-42, INC-115): the notes are written in B3, as the
/// reader shows them. While a notes field is being written the
/// [NoteFormatBar] is pinned over the Save button (bold, italic, colour,
/// size). "Add photo" under a section's notes asks for the camera or the
/// gallery ([ReviewerPhotoSourceSheet]) and puts the photo at the cursor of
/// the section's notes field written in last (after the notes when none
/// was), cutting the notes there; a further "Notes" field follows each
/// photo. A photo has a remove button (the notes around it join again) and
/// opens full screen on a tap. A section holds up to
/// [ReviewerSectionDraft.maxPhotos]. A photo that cannot be picked shows a
/// notice.
///
/// Code (D-50, no frame): "Add code" beside "Add photo" puts an empty code
/// block at the cursor the same way ([CodeEntryField]: the language and
/// the code, with a remove button) and puts the cursor in it. An empty code
/// block is left out on save. A section holds up to
/// [ReviewerSectionDraft.maxCodes].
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
      'Type or paste your notes, style them and add photos or code. Give each '
      'section a heading; a blank line starts a new paragraph.';
  static const titleLabel = 'Reviewer title';
  static const titleHint = 'Name your reviewer';
  static const headingLabel = 'Heading';
  static const headingHint = 'Input devices';
  static const notesLabel = 'Notes';
  static const notesHint = 'Type or paste your notes here';
  static const moreNotesHint = 'Keep writing here';
  static const addSectionLabel = 'Add section';
  static const addPhotoLabel = 'Add photo';
  static const addCodeLabel = 'Add code';
  static const saveLabel = 'Save reviewer';
  static const saveChangesLabel = 'Save changes';

  /// How many lines the first notes field shows at least.
  static const notesMinLines = 4;

  /// How many lines a notes field after a photo shows at least.
  static const moreNotesMinLines = 2;

  /// "Section 2".
  static String sectionLabelOf(int number) => 'Section $number';

  /// "Actions for section 2", read by screen readers on the more button.
  static String moreLabelOf(int number) => 'Actions for section $number';

  /// "Photo 1 of section 2", read by screen readers on a photo.
  static String photoLabelOf(int section, int photo) =>
      'Photo $photo of section $section';

  /// "Remove photo 1 of section 2".
  static String removePhotoLabelOf(int section, int photo) =>
      'Remove photo $photo of section $section';

  /// Under the sections while it cannot be saved. Provisional.
  static const unfinishedNote =
      'Add a title, choose a class and write some notes to save it.';

  /// Under the sections when they are full.
  static const fullNote =
      'A reviewer holds up to ${ReviewerDraft.maxSections} sections.';

  static const titleMissing = 'Add a title for your reviewer.';
  static const notesMissing = 'Write some notes in at least one section.';

  static const saveFailedTitle = "Couldn't save your reviewer";
  static const saveFailedMessage = 'Check your connection and try again.';
  static const photoFailedTitle = "Couldn't add the photo";
  static const photoFailedMessage = 'Try again, or choose another photo.';

  static const titleKey = ValueKey('reviewer-title');
  static const addSectionKey = ValueKey('reviewer-add-section');
  static ValueKey<String> headingKeyOf(int index) =>
      ValueKey('reviewer-heading-$index');

  /// Notes field [block] of section [index]: 0 before the first photo.
  static ValueKey<String> notesKeyOf(int index, [int block = 0]) => ValueKey(
    block == 0 ? 'reviewer-notes-$index' : 'reviewer-notes-$index-$block',
  );
  static ValueKey<String> addPhotoKeyOf(int index) =>
      ValueKey('reviewer-add-photo-$index');
  static ValueKey<String> photoKeyOf(int index, int photo) =>
      ValueKey('reviewer-photo-$index-$photo');
  static ValueKey<String> removePhotoKeyOf(int index, int photo) =>
      ValueKey('reviewer-remove-photo-$index-$photo');

  /// Keys of section [index]'s "Add code" and of its code block at insert
  /// [insert] (counted with the photos, as the blocks are).
  static ValueKey<String> addCodeKeyOf(int index) =>
      ValueKey('reviewer-add-code-$index');
  static ValueKey<String> codeKeyOf(int index, int insert) =>
      ValueKey('reviewer-code-$index-$insert');
  static ValueKey<String> codeLanguageKeyOf(int index, int insert) =>
      ValueKey('reviewer-code-language-$index-$insert');
  static ValueKey<String> removeCodeKeyOf(int index, int insert) =>
      ValueKey('reviewer-remove-code-$index-$insert');

  /// "Remove code block 1 of section 2".
  static String removeCodeLabelOf(int section, int code) =>
      'Remove code block $code of section $section';

  @override
  ConsumerState<WriteReviewerScreen> createState() =>
      _WriteReviewerScreenState();
}

/// A notes field of a section: its controller and focus.
final class _NotesBlock {
  _NotesBlock(StyledText notes)
    : controller = RichNotesController(notes: notes),
      focus = FocusNode();

  final RichNotesController controller;
  final FocusNode focus;

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

/// A code block's field (D-50): its controller and focus.
final class _CodeBox {
  _CodeBox(String code)
    : controller = TextEditingController(text: code),
      focus = FocusNode();

  final TextEditingController controller;
  final FocusNode focus;

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

/// The fields of one section; [id] keeps them with their section when
/// sections move.
final class _SectionFields {
  _SectionFields(this.id, ReviewerSectionDraft section)
    : heading = TextEditingController(text: section.heading);

  final int id;
  final TextEditingController heading;
  var blocks = <_NotesBlock>[];

  /// The code blocks' fields, by their insert's place.
  var codes = <int, _CodeBox>{};

  /// The notes field written in last; null before any was.
  _NotesBlock? lastWritten;

  void dispose() {
    heading.dispose();
    for (final b in blocks) {
      b.dispose();
    }
    for (final c in codes.values) {
      c.dispose();
    }
  }
}

class _WriteReviewerScreenState extends ConsumerState<WriteReviewerScreen> {
  /// Set once the reviewer is loaded.
  TextEditingController? _title;
  List<_SectionFields>? _sections;
  var _nextId = 0;

  /// The notes field being written; the formatting bar acts on it.
  RichNotesController? _active;

  /// The last photo could not be picked.
  var _photoFailed = false;

  final _titleFocus = FocusNode();

  /// Where the page scrolls to when Save finds the field missing.
  final _titleAnchor = GlobalKey();
  final _classAnchor = GlobalKey();
  final _notesAnchor = GlobalKey();

  ReviewerEditorController get _controller =>
      ref.read(reviewerEditorControllerProvider(widget.materialId).notifier);

  @override
  void dispose() {
    _disposeFields();
    _titleFocus.dispose();
    super.dispose();
  }

  void _disposeFields() {
    _title?.dispose();
    for (final s in _sections ?? const <_SectionFields>[]) {
      s.dispose();
    }
  }

  _SectionFields _fieldsOf(ReviewerSectionDraft section) {
    final fields = _SectionFields(_nextId++, section);
    _setBlocks(fields, section);
    return fields;
  }

  /// Gives [fields] a notes field per block of [section].
  void _setBlocks(_SectionFields fields, ReviewerSectionDraft section) {
    for (final b in fields.blocks) {
      if (identical(b.controller, _active)) _active = null;
      b.dispose();
    }
    for (final c in fields.codes.values) {
      c.dispose();
    }
    fields
      ..lastWritten = null
      ..blocks = [for (final notes in section.notes) _block(fields, notes)]
      ..codes = {
        for (final (i, insert) in section.inserts.indexed)
          if (insert is ReviewerCode) i: _CodeBox(insert.code),
      };
  }

  _NotesBlock _block(_SectionFields fields, StyledText notes) {
    final block = _NotesBlock(notes);
    block.controller.onNotesChanged = (notes) => _onNotes(block, notes);
    block.focus.addListener(() {
      if (!mounted) return;
      if (block.focus.hasFocus) {
        fields.lastWritten = block;
        setState(() => _active = block.controller);
      } else if (identical(_active, block.controller)) {
        setState(() => _active = null);
      }
    });
    return block;
  }

  void _onNotes(_NotesBlock block, StyledText notes) {
    for (final (s, fields) in (_sections ?? const <_SectionFields>[]).indexed) {
      final b = fields.blocks.indexOf(block);
      if (b >= 0) return _controller.setNotes(s, b, notes);
    }
  }

  ReviewerSectionDraft? _sectionAt(int index) {
    final sections = ref
        .read(reviewerEditorControllerProvider(widget.materialId))
        .value
        ?.draft
        .sections;
    if (sections == null || index >= sections.length) return null;
    return sections[index];
  }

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
    _disposeFields();
    setState(() {
      _title = null;
      _sections = null;
      _active = null;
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
          final removed = sections.removeAt(index);
          if (removed.blocks.any((b) => identical(b.controller, _active))) {
            _active = null;
          }
          removed.dispose();
          if (sections.isEmpty) {
            sections.add(_fieldsOf(const ReviewerSectionDraft()));
          }
      }
    });
  }

  /// Puts a photo at the cursor of the section's notes field written in
  /// last, or after its notes.
  Future<void> _addPhoto(int index) async {
    final fields = _sections![index];
    final last = fields.lastWritten;
    final block = last == null ? -1 : fields.blocks.indexOf(last);
    final selection = last?.controller.selection;
    final at = selection != null && selection.isValid ? selection.end : null;
    FocusScope.of(context).unfocus();
    final source = await showReviewerPhotoSources(context);
    if (!mounted || source == null) return;
    final picker = ref.read(notePickerProvider);
    PickedNote? picked;
    try {
      picked = switch (source) {
        ReviewerPhotoSource.camera => await picker.takePhoto(),
        ReviewerPhotoSource.gallery => await picker.choosePhoto(),
      };
    } on Object {
      if (mounted) setState(() => _photoFailed = true);
      return;
    }
    if (!mounted || picked == null) return;
    final path = picked.path;
    if (path == null) {
      setState(() => _photoFailed = true);
      return;
    }
    final i = _sections!.indexOf(fields);
    if (i < 0) return;
    final added = _controller.addPhoto(
      i,
      ReviewerPhoto(path),
      block: block >= 0 ? block : null,
      at: block >= 0 ? at : null,
    );
    if (!added) return;
    setState(() {
      _photoFailed = false;
      _setBlocks(fields, _sectionAt(i)!);
    });
  }

  /// Puts an empty code block at the cursor of the section's notes field
  /// written in last, or after its notes, and the cursor in it (D-50).
  void _addCode(int index) {
    final fields = _sections![index];
    final last = fields.lastWritten;
    final block = last == null ? -1 : fields.blocks.indexOf(last);
    final selection = last?.controller.selection;
    final at = selection != null && selection.isValid ? selection.end : null;
    // The new block's place among the inserts: after the notes block it
    // cuts, or after the last one.
    final insert = block >= 0 ? block : fields.blocks.length - 1;
    FocusScope.of(context).unfocus();
    final added = _controller.addCode(
      index,
      block: block >= 0 ? block : null,
      at: block >= 0 ? at : null,
    );
    if (!added) return;
    final section = _sectionAt(index);
    if (section == null) return;
    setState(() => _setBlocks(fields, section));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) fields.codes[insert]?.focus.requestFocus();
    });
  }

  /// Scrolls to the first field Save found missing and puts the cursor in
  /// it.
  Future<void> _showMissing() async {
    final missing = ref
        .read(reviewerEditorControllerProvider(widget.materialId))
        .value
        ?.missing;
    if (missing == null || missing.isEmpty) return;
    // The marks are drawn first.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final (anchor, focus) = switch (missing.first) {
      ReviewerDraftField.title => (_titleAnchor, _titleFocus),
      ReviewerDraftField.classId => (_classAnchor, null),
      ReviewerDraftField.notes => (
        _notesAnchor,
        _sections?.firstOrNull?.blocks.firstOrNull?.focus,
      ),
    };
    final target = anchor.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
    }
    if (mounted) focus?.requestFocus();
  }

  /// Takes out a photo or a code block; the notes around it join.
  void _removeInsert(int index, int insert) {
    FocusScope.of(context).unfocus();
    _controller.removeInsert(index, insert);
    final section = _sectionAt(index);
    if (section == null) return;
    setState(() => _setBlocks(_sections![index], section));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final material = await _controller.save();
    if (!mounted) return;
    if (material == null) return _showMissing();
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
    // Kept for "Add photo" while the page is open.
    ref.watch(notePickerProvider);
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
    final active = _active;
    final missing = state.missing;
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
        onPrimary: state.saving ? null : _save,
        footer: active == null
            ? null
            : NoteFormatBar(key: ObjectKey(active), controller: active),
        children: [
          if (state.saveFailed)
            const AppAlert(
              tone: AppAlertTone.error,
              title: WriteReviewerScreen.saveFailedTitle,
              message: WriteReviewerScreen.saveFailedMessage,
            ),
          if (_photoFailed)
            AppAlert(
              tone: AppAlertTone.error,
              title: WriteReviewerScreen.photoFailedTitle,
              message: WriteReviewerScreen.photoFailedMessage,
              onClose: () => setState(() => _photoFailed = false),
            ),
          KeyedSubtree(
            key: _titleAnchor,
            child: ManualQuizFieldRow(
              key: WriteReviewerScreen.titleKey,
              label: WriteReviewerScreen.titleLabel,
              hint: WriteReviewerScreen.titleHint,
              controller: title,
              focusNode: _titleFocus,
              onChanged: _controller.setTitle,
              textCapitalization: TextCapitalization.words,
              errorText: missing.contains(ReviewerDraftField.title)
                  ? WriteReviewerScreen.titleMissing
                  : null,
            ),
          ),
          KeyedSubtree(
            key: _classAnchor,
            child: AddReviewerSaveTo(
              status: ClassesStatus.ready,
              classes: state.classes,
              selectedId: draft.classId,
              onSelected: _controller.selectClass,
              onRetry: () => ref.invalidate(provider),
              onJoin: _joinClass,
              missing: missing.contains(ReviewerDraftField.classId),
            ),
          ),
          for (final (i, fields) in sections.indexed)
            _Section(
              key: ValueKey(fields.id),
              index: i,
              fields: fields,
              inserts: i < draft.sections.length
                  ? draft.sections[i].inserts
                  : const [],
              canAddPhoto:
                  i < draft.sections.length && draft.sections[i].canAddPhoto,
              canAddCode:
                  i < draft.sections.length && draft.sections[i].canAddCode,
              onHeading: (text) => _controller.setHeading(i, text),
              onMore: () => _more(i),
              onAddPhoto: () => _addPhoto(i),
              onAddCode: () => _addCode(i),
              onRemoveInsert: (insert) => _removeInsert(i, insert),
              onCode: (insert, code) => _controller.setCode(i, insert, code),
              onCodeLanguage: (insert, language) =>
                  _controller.setCodeLanguage(i, insert, language),
              notesAnchor: i == 0 ? _notesAnchor : null,
              notesError: i == 0 && missing.contains(ReviewerDraftField.notes)
                  ? WriteReviewerScreen.notesMissing
                  : null,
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
            _Note(
              WriteReviewerScreen.unfinishedNote,
              warning: state.showMissing,
            ),
        ],
      ),
    );
  }
}

/// One section: "Section 2" (S2) with the more button, the heading field,
/// then its notes fields with a photo or a code block between each two, and
/// "Add photo" and "Add code"; 8 apart.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.index,
    required this.fields,
    required this.inserts,
    required this.canAddPhoto,
    required this.canAddCode,
    required this.onHeading,
    required this.onMore,
    required this.onAddPhoto,
    required this.onAddCode,
    required this.onRemoveInsert,
    required this.onCode,
    required this.onCodeLanguage,
    this.notesAnchor,
    this.notesError,
  });

  final int index;
  final _SectionFields fields;
  final List<ReviewerInsert> inserts;
  final bool canAddPhoto;
  final bool canAddCode;
  final ValueChanged<String> onHeading;
  final VoidCallback onMore;
  final VoidCallback onAddPhoto;
  final VoidCallback onAddCode;
  final ValueChanged<int> onRemoveInsert;

  /// Code block [insert]'s code or language changed.
  final void Function(int insert, String code) onCode;
  final void Function(int insert, String language) onCodeLanguage;

  /// Insert [insert] (a photo or a code block), numbered among its kind
  /// from 1.
  Widget _insert(int insert) {
    final number = index + 1;
    final item = inserts[insert];
    final ofKind = inserts
        .take(insert + 1)
        .where((i) => i.runtimeType == item.runtimeType)
        .length;
    return switch (item) {
      ReviewerPhoto(:final path) => _Photo(
        key: WriteReviewerScreen.photoKeyOf(index, insert),
        section: number,
        number: ofKind,
        path: path,
        removeKey: WriteReviewerScreen.removePhotoKeyOf(index, insert),
        onRemove: () => onRemoveInsert(insert),
      ),
      ReviewerCode(:final language) => CodeEntryField(
        key: WriteReviewerScreen.codeKeyOf(index, insert),
        controller: fields.codes[insert]!.controller,
        focusNode: fields.codes[insert]!.focus,
        language: language,
        onCode: (code) => onCode(insert, code),
        onLanguage: (l) => onCodeLanguage(insert, l),
        languageKey: WriteReviewerScreen.codeLanguageKeyOf(index, insert),
        removeKey: WriteReviewerScreen.removeCodeKeyOf(index, insert),
        removeLabel: WriteReviewerScreen.removeCodeLabelOf(number, ofKind),
        onRemove: () => onRemoveInsert(insert),
      ),
    };
  }

  /// Marks the first notes field, for the scroll to a missing field.
  final Key? notesAnchor;

  /// Shown under the first notes field.
  final String? notesError;

  @override
  Widget build(BuildContext context) {
    final number = index + 1;
    final notesStyle = AppTypography.b3.copyWith(
      color: context.colors.textSecondary,
    );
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
        for (final (b, block) in fields.blocks.indexed) ...[
          if (b > 0 && b - 1 < inserts.length) ...[
            const SizedBox(height: AppSpacing.xs),
            _insert(b - 1),
          ],
          const SizedBox(height: AppSpacing.xs),
          KeyedSubtree(
            key: b == 0 ? notesAnchor : null,
            child: ManualQuizFieldRow(
              errorText: b == 0 ? notesError : null,
              key: WriteReviewerScreen.notesKeyOf(index, b),
              label: WriteReviewerScreen.notesLabel,
              hint: b == 0
                  ? WriteReviewerScreen.notesHint
                  : WriteReviewerScreen.moreNotesHint,
              controller: block.controller,
              focusNode: block.focus,
              textStyle: notesStyle,
              // The controller reports the text and its looks.
              onChanged: (_) {},
              multiline: true,
              minLines: b == 0
                  ? WriteReviewerScreen.notesMinLines
                  : WriteReviewerScreen.moreNotesMinLines,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton(
              key: WriteReviewerScreen.addPhotoKeyOf(index),
              label: WriteReviewerScreen.addPhotoLabel,
              leadingIcon: AppIcons.imagePlus,
              onPressed: canAddPhoto ? onAddPhoto : null,
              size: AppButtonSize.small,
              style: AppButtonStyle.outline,
            ),
            AppButton(
              key: WriteReviewerScreen.addCodeKeyOf(index),
              label: WriteReviewerScreen.addCodeLabel,
              leadingIcon: AppIcons.codeXml,
              onPressed: canAddCode ? onAddCode : null,
              size: AppButtonSize.small,
              style: AppButtonStyle.outline,
            ),
          ],
        ),
      ],
    );
  }
}

/// A photo in the editor: the [ReviewerPhotoImage] (a tap opens it full
/// screen) with a small grey remove button 8 in from its top right.
class _Photo extends StatelessWidget {
  const _Photo({
    super.key,
    required this.section,
    required this.number,
    required this.path,
    required this.removeKey,
    required this.onRemove,
  });

  final int section;
  final int number;
  final String path;
  final Key removeKey;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ReviewerPhotoImage(
        path: path,
        semanticLabel: WriteReviewerScreen.photoLabelOf(section, number),
        onTap: () => unawaited(showReviewerPhoto(context, path)),
      ),
      Positioned(
        top: AppSpacing.xs,
        right: AppSpacing.xs,
        child: AppButton.icon(
          key: removeKey,
          icon: AppIcons.x,
          semanticLabel: WriteReviewerScreen.removePhotoLabelOf(
            section,
            number,
          ),
          onPressed: onRemove,
          size: AppButtonSize.small,
          tone: AppButtonTone.neutral,
        ),
      ),
    ],
  );
}

/// A C1 line under the sections: Grey-400, or Ember-700 as a [warning].
class _Note extends StatelessWidget {
  const _Note(this.text, {this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTypography.c1.copyWith(
      color: warning ? AppColors.ember700 : context.colors.textGrey,
    ),
  );
}
