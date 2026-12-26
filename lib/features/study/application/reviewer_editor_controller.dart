import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/reviewer_draft.dart';
import '../../../data/models/study_class.dart';
import '../../../data/models/styled_text.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import 'classes_providers.dart';
import 'reader_controller.dart';
import 'study_materials_providers.dart';

/// What the reviewer editor shows (D-41): the reviewer as written, the
/// student's classes for "Save to", and where saving stands.
final class ReviewerEditorState {
  const ReviewerEditorState({
    this.draft = const ReviewerDraft(),
    this.classes = const [],
    this.saving = false,
    this.saveFailed = false,
    this.showMissing = false,
  });

  final ReviewerDraft draft;
  final List<StudyClass> classes;

  /// The reviewer is being saved.
  final bool saving;

  /// The last save failed; the page says so and saving works again.
  final bool saveFailed;

  /// Save was tapped while something was missing: the page marks what
  /// ([missing]) until the reviewer is saved.
  final bool showMissing;

  /// What the page marks as missing: nothing until Save was tapped.
  List<ReviewerDraftField> get missing =>
      showMissing ? draft.missing : const [];

  /// Saving needs a title, a class, some text and no save running.
  bool get canSave => !saving && draft.isComplete;

  /// Another section fits ([ReviewerDraft.maxSections]).
  bool get canAddSection => draft.sections.length < ReviewerDraft.maxSections;

  ReviewerEditorState copyWith({
    ReviewerDraft? draft,
    List<StudyClass>? classes,
    bool? saving,
    bool? saveFailed,
    bool? showMissing,
  }) => ReviewerEditorState(
    draft: draft ?? this.draft,
    classes: classes ?? this.classes,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    showMissing: showMissing ?? this.showMissing,
  );
}

/// Drives the reviewer editor (D-41) for a new reviewer ([materialId] null:
/// one empty section, saved to the first class) or for the student's
/// written reviewer [materialId] (its title, class and sections loaded from
/// the reader). The classes load with it; a reviewer not written by the
/// student fails to load.
///
/// Edits clear a failed save. [save] writes the reviewer through
/// `MaterialRepository.saveWrittenReviewer` and returns it, or null when it
/// is not complete (then the page marks what is missing), a save runs, or
/// it failed. The provider stays alive
/// until the write is done; the Study lists, the class pages and an open
/// reader of it reload.
class ReviewerEditorController extends AsyncNotifier<ReviewerEditorState> {
  ReviewerEditorController(this.materialId);

  final String? materialId;

  @override
  Future<ReviewerEditorState> build() async {
    final classes = await ref.watch(classRepositoryProvider).fetchClasses();
    final materialId = this.materialId;
    if (materialId == null) {
      return ReviewerEditorState(
        draft: ReviewerDraft(classId: classes.firstOrNull?.id),
        classes: classes,
      );
    }
    final (material, sections) = await (
      ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
      ref.watch(readerRepositoryProvider).fetchSections(materialId),
    ).wait;
    if (material.source != MaterialSource.written) {
      throw RepositoryException('"$materialId" was not written by you');
    }
    return ReviewerEditorState(
      draft: ReviewerDraft(
        title: material.title,
        classId: material.classId,
        sections: [
          for (final s in sections) ReviewerSectionDraft.fromSection(s),
          if (sections.isEmpty) const ReviewerSectionDraft(),
        ],
      ),
      classes: classes,
    );
  }

  void setTitle(String title) => _editDraft((d) => d.copyWith(title: title));

  void selectClass(String classId) =>
      _editDraft((d) => d.copyWith(classId: classId));

  void setHeading(int index, String heading) => _editSections(
    index,
    (list) => list[index] = list[index].copyWith(heading: heading),
  );

  /// Block [block] of section [index]'s notes is now [notes].
  void setNotes(int index, int block, StyledText notes) =>
      _editSections(index, (list) {
        final section = list[index];
        if (block < 0 || block >= section.notes.length) return;
        list[index] = section.copyWith(
          notes: [...section.notes]..[block] = notes,
        );
      });

  /// Puts [photo] in section [index] at [at] in block [block] (the end of
  /// the notes when not given; see [ReviewerSectionDraft.withInsert]).
  /// False when the section is full or not there.
  bool addPhoto(int index, ReviewerPhoto photo, {int? block, int? at}) =>
      _addInsert(index, photo, (s) => s.canAddPhoto, block: block, at: at);

  /// Puts an empty code block (D-50) in section [index], as [addPhoto]
  /// puts a photo. False when the section is full or not there.
  bool addCode(int index, {String language = '', int? block, int? at}) =>
      _addInsert(
        index,
        ReviewerCode(language: language),
        (s) => s.canAddCode,
        block: block,
        at: at,
      );

  bool _addInsert(
    int index,
    ReviewerInsert insert,
    bool Function(ReviewerSectionDraft section) fits, {
    int? block,
    int? at,
  }) {
    final sections = state.value?.draft.sections;
    if (sections == null || index < 0 || index >= sections.length) {
      return false;
    }
    if (!fits(sections[index])) return false;
    _editSections(
      index,
      (list) =>
          list[index] = list[index].withInsert(insert, block: block, at: at),
    );
    return true;
  }

  /// Takes insert [insert] (a photo or a code block) out of section
  /// [index]; the notes around it join.
  void removeInsert(int index, int insert) => _editSections(
    index,
    (list) => list[index] = list[index].withoutInsert(insert),
  );

  /// The code of code block [insert] of section [index] is now [code].
  void setCode(int index, int insert, String code) =>
      _editCode(index, insert, (c) => c.copyWith(code: code));

  /// The language of code block [insert] of section [index] is now
  /// [language] (a name such as `python`; empty for none).
  void setCodeLanguage(int index, int insert, String language) =>
      _editCode(index, insert, (c) => c.copyWith(language: language));

  void _editCode(
    int index,
    int insert,
    ReviewerCode Function(ReviewerCode code) change,
  ) => _editSections(index, (list) {
    final section = list[index];
    if (insert < 0 || insert >= section.inserts.length) return;
    if (section.inserts[insert] case final ReviewerCode code) {
      list[index] = section.withInsertAt(insert, change(code));
    }
  });

  /// Adds an empty section at the end and returns its index; null when the
  /// reviewer is full or not loaded.
  int? addSection() {
    final current = state.value;
    if (current == null || !current.canAddSection) return null;
    _editDraft(
      (d) =>
          d.copyWith(sections: [...d.sections, const ReviewerSectionDraft()]),
    );
    return current.draft.sections.length;
  }

  /// Removes the section at [index]; the last one left is emptied instead,
  /// so there is always a section to write in.
  void removeSection(int index) => _editSections(index, (list) {
    list.removeAt(index);
    if (list.isEmpty) list.add(const ReviewerSectionDraft());
  });

  /// Moves the section at [index] one place up ([by] -1) or down (+1).
  void moveSection(int index, int by) {
    final target = index + by;
    _editSections(index, (list) {
      if (target < 0 || target >= list.length) return;
      list.insert(target, list.removeAt(index));
    });
  }

  void _editSections(
    int index,
    void Function(List<ReviewerSectionDraft>) change,
  ) {
    final sections = state.value?.draft.sections;
    if (sections == null || index < 0 || index >= sections.length) return;
    final next = List.of(sections);
    change(next);
    _editDraft((d) => d.copyWith(sections: next));
  }

  void _editDraft(ReviewerDraft Function(ReviewerDraft) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(draft: change(current.draft), saveFailed: false),
    );
  }

  /// Saves the reviewer. When something is missing nothing is saved and
  /// the page is told to mark it ([ReviewerEditorState.showMissing]).
  Future<StudyMaterial?> save() async {
    final current = state.value;
    if (current == null || current.saving) return null;
    if (!current.draft.isComplete) {
      state = AsyncData(current.copyWith(showMissing: true));
      return null;
    }
    final keepAlive = ref.keepAlive();
    state = AsyncData(current.copyWith(saving: true, saveFailed: false));
    try {
      final material = await ref
          .read(materialRepositoryProvider)
          .saveWrittenReviewer(current.draft, materialId: materialId);
      if (!ref.mounted) return null;
      invalidateStudyMaterials(ref.invalidate);
      ref
        ..invalidate(studyToolMaterialsProvider)
        ..invalidate(courseProvider)
        ..invalidate(courseReviewersProvider)
        ..invalidate(readerControllerProvider(material.id))
        ..invalidate(readerMindMapProvider(material.id));
      state = AsyncData(state.requireValue.copyWith(saving: false));
      return material;
    } on Object {
      if (ref.mounted) {
        state = AsyncData(
          state.requireValue.copyWith(saving: false, saveFailed: true),
        );
      }
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

/// The editor of a new reviewer (null) or of the written reviewer with this
/// id.
final reviewerEditorControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewerEditorController, ReviewerEditorState, String?>(
      ReviewerEditorController.new,
    );
