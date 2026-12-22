import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/device/note_picker.dart';
import '../../../data/models/material.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';
import 'classes_providers.dart';
import 'study_materials_providers.dart';

/// The three ways to bring notes in: the tiles of Add reviewer (86).
enum AddReviewerSource { takePhoto, uploadFile, pasteText }

/// "When would you like to review?" (86): the recap quiz right after the
/// reviewer is created, or saved for later.
enum ReviewTiming { rightAfterCreating, later }

/// Where loading the student's classes (the "Save to" list) stands.
enum ClassesStatus { loading, ready, failed }

/// One row of "Uploads" (86): a file going up, a finished one, or one whose
/// upload failed. [id] is unique within a screen and keys the row.
final class UploadEntry {
  const UploadEntry({
    required this.id,
    required this.item,
    this.failed = false,
  });

  final int id;

  /// The file name, the bytes sent so far and the total.
  final UploadItem item;

  /// The upload broke off; the row offers a retry and a remove.
  final bool failed;

  String get fileName => item.fileName;

  /// Finished: this file goes into the reviewer.
  bool get isDone => !failed && item.isDone;

  /// Still going up ("0.8MB / 2MB", a progress bar, a cancel).
  bool get isUploading => !failed && !item.isDone;

  UploadEntry copyWith({UploadItem? item, bool? failed}) => UploadEntry(
    id: id,
    item: item ?? this.item,
    failed: failed ?? this.failed,
  );
}

/// What Add reviewer (86) shows: the source tile last used, the upload rows,
/// the "Save to" class, the recap options and where Continue stands.
final class AddReviewerState {
  const AddReviewerState({
    this.classesStatus = ClassesStatus.loading,
    this.classes = const [],
    this.selectedClassId,
    this.source,
    this.uploads = const [],
    this.recapQuiz = true,
    this.timing = ReviewTiming.rightAfterCreating,
    this.creating = false,
    this.createFailed = false,
    this.created,
    this.interrupted = false,
  });

  /// Whether the class list is loading, loaded or failed. A reload keeps the
  /// [classes] it already has.
  final ClassesStatus classesStatus;

  /// The classes the student is in; empty until loaded.
  final List<StudyClass> classes;

  /// The class picked in "Save to"; null until the student picks one, which
  /// leaves the first class.
  final String? selectedClassId;

  /// The tile used last, shown selected; null until one is used.
  final AddReviewerSource? source;
  final List<UploadEntry> uploads;

  /// "Just had class?": a recap quiz from today's notes. On by default.
  final bool recapQuiz;

  /// "When would you like to review?". Right after creating by default.
  final ReviewTiming timing;

  /// The reviewer is being created.
  final bool creating;

  /// Creating failed; Continue works again.
  final bool createFailed;

  /// The reviewer that was created. Set once; the screen moves on to it.
  final StudyMaterial? created;

  /// An upload broke off since the student last saw "Couldn't import the
  /// file" (CS12); cleared by its Try again and Back.
  final bool interrupted;

  /// The files whose upload broke off, in the order they were added.
  List<UploadEntry> get failedUploads => [
    for (final u in uploads)
      if (u.failed) u,
  ];

  /// "Couldn't import the file" (CS12) covers the page: an upload broke off
  /// and its row is still there.
  bool get showsInterruption => interrupted && uploads.any((u) => u.failed);

  /// The class in "Save to": the one picked, else the first. Null while
  /// there are no classes.
  StudyClass? get selectedClass {
    if (classes.isEmpty) return null;
    for (final c in classes) {
      if (c.id == selectedClassId) return c;
    }
    return classes.first;
  }

  /// The files that go into the reviewer, in the order they were added.
  List<UploadItem> get finishedItems => [
    for (final u in uploads)
      if (u.isDone) u.item,
  ];

  bool get hasFinishedUpload => uploads.any((u) => u.isDone);

  /// A file is still going up.
  bool get hasUploading => uploads.any((u) => u.isUploading);

  /// Nothing to continue with yet: no finished file, or one still going up.
  /// "Select or import notes to continue" shows under Continue meanwhile.
  bool get waitingForNotes => !hasFinishedUpload || hasUploading;

  /// Continue needs a finished file, none still going up (so no file is left
  /// out unseen; frame 86 draws Continue enabled with a file at 40 %, but it
  /// is one static frame) and a class to save to. A failed file does not hold
  /// it back: its row says so, and Continue leaves it out.
  bool get canContinue =>
      !creating && created == null && !waitingForNotes && selectedClass != null;

  AddReviewerState copyWith({
    ClassesStatus? classesStatus,
    List<StudyClass>? classes,
    String? selectedClassId,
    AddReviewerSource? source,
    List<UploadEntry>? uploads,
    bool? recapQuiz,
    ReviewTiming? timing,
    bool? creating,
    bool? createFailed,
    StudyMaterial? created,
    bool? interrupted,
  }) => AddReviewerState(
    classesStatus: classesStatus ?? this.classesStatus,
    classes: classes ?? this.classes,
    selectedClassId: selectedClassId ?? this.selectedClassId,
    source: source ?? this.source,
    uploads: uploads ?? this.uploads,
    recapQuiz: recapQuiz ?? this.recapQuiz,
    timing: timing ?? this.timing,
    creating: creating ?? this.creating,
    createFailed: createFailed ?? this.createFailed,
    created: created ?? this.created,
    interrupted: interrupted ?? this.interrupted,
  );
}

/// The title of a reviewer made from [uploads]: the first file's name without
/// its extension, `_` and `-` read as spaces ("Lecture_notes.pdf" becomes
/// "Lecture notes"). There is no title field in the design (86) and the
/// reviewer's week cannot be told, so "Week N" is not used. Falls back to
/// [fallbackReviewerTitle] when there is no usable name.
String reviewerTitleFrom(Iterable<UploadItem> uploads) {
  final name = uploads.firstOrNull?.fileName ?? '';
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final words = stem.replaceAll(RegExp(r'[_\-\s]+'), ' ').trim();
  return words.isEmpty ? fallbackReviewerTitle : words;
}

/// The title when no file name gives one.
const fallbackReviewerTitle = 'New reviewer';

/// Drives Add reviewer (86): brings files and pasted text in, uploads them,
/// remembers where to save the reviewer and the recap options, and creates the
/// reviewer.
///
/// **Sources.** [takePhoto] and [chooseFile] open the device's camera and
/// file chooser (`notePickerProvider`, task 10.3) and start an upload of
/// what was picked through the repository, so the progress is real. Backing
/// out adds nothing; one picker is open at a time; a picker that fails is
/// reported and adds nothing. Tests and renders pick the design's samples
/// (`IMG_2042.jpg`, 2 MB; `Lecture_notes.pdf`, 3 MB; the names count up).
/// "Paste text" opens the reviewer editor instead (D-41), so typed notes
/// are kept.
///
/// **Uploads.** Each [UploadEntry] listens to its own `upload` stream.
/// [remove] cancels a file still going up or drops a finished or failed one;
/// a stream that fails, or ends before the last byte, marks its row failed
/// and [retry] starts it again. A failure also raises "Couldn't import the
/// file" (v2 CS12, [AddReviewerState.showsInterruption]): [retryFailed]
/// starts every failed file again, [dismissInterruption] returns to the
/// page, where the failed rows keep their Retry. Every stream is cancelled when the screen is
/// left, and answers that arrive afterwards are dropped (`ref.mounted`).
///
/// **Classes.** The "Save to" list loads by itself; a failed or empty list is
/// shown inline, so the sources and uploads keep working. [reloadClasses]
/// loads it again ("Try again", and after Join a class).
///
/// **Continue.** [create] needs a finished file, none still going up and a
/// class ([AddReviewerState.canContinue]). It saves the reviewer from the
/// finished files; a failed one is left out. A second call while the first
/// runs, or after it succeeded, does nothing. The provider stays alive until
/// the write is done, even if the student leaves meanwhile.
///
/// GAP-31: the recap quiz and the review timing are kept here
/// ([setRecapQuiz], [setTiming]) but not acted on until the AI phases (quiz
/// generation, Phase 7/12). Nothing reads them yet.
class AddReviewerController extends Notifier<AddReviewerState> {
  final _subscriptions = <int, StreamSubscription<UploadItem>>{};
  int _nextId = 1;
  late NotePicker _picker;

  /// A picker is open: another tap waits for it.
  bool _picking = false;

  /// Counts class loads; a load is current while its number is.
  int _classRun = 0;

  @override
  AddReviewerState build() {
    _nextId = 1;
    _picking = false;
    // Watched, so a fresh screen gets a fresh picker (the samples restart).
    _picker = ref.watch(notePickerProvider);
    ref.onDispose(_cancelUploads);
    // After build has returned the initial state: the load sets the state.
    scheduleMicrotask(_loadClasses);
    return const AddReviewerState();
  }

  void _cancelUploads() {
    for (final subscription in _subscriptions.values) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  Future<void> _loadClasses() async {
    if (!ref.mounted) return;
    final run = ++_classRun;
    try {
      final classes = await ref.read(classRepositoryProvider).fetchClasses();
      if (!ref.mounted || run != _classRun) return;
      state = state.copyWith(
        classesStatus: ClassesStatus.ready,
        classes: classes,
      );
    } on Object {
      if (!ref.mounted || run != _classRun) return;
      state = state.copyWith(classesStatus: ClassesStatus.failed);
    }
  }

  /// Loads the classes again: "Try again" after a failure, and after Join a
  /// class. The classes already loaded stay until the new answer arrives.
  void reloadClasses() {
    if (!ref.mounted) return;
    state = state.copyWith(classesStatus: ClassesStatus.loading);
    unawaited(_loadClasses());
  }

  /// "Save to": puts the reviewer in the class [classId].
  void selectClass(String classId) {
    state = state.copyWith(selectedClassId: classId);
  }

  /// "Take photo": the camera (an image file on desktop builds), then the
  /// photo's upload.
  Future<void> takePhoto() =>
      _pick(AddReviewerSource.takePhoto, (picker) => picker.takePhoto());

  /// "Upload file": the file chooser, then the file's upload.
  Future<void> chooseFile() =>
      _pick(AddReviewerSource.uploadFile, (picker) => picker.chooseFile());

  Future<void> _pick(
    AddReviewerSource source,
    Future<PickedNote?> Function(NotePicker picker) open,
  ) async {
    if (_picking) return;
    _picking = true;
    final PickedNote? note;
    try {
      note = await open(_picker);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'classmeet',
          context: ErrorDescription('while picking notes to upload'),
        ),
      );
      return;
    } finally {
      _picking = false;
    }
    if (note == null || !ref.mounted) return;
    startUpload(note.name, note.sizeBytes, source: source);
  }

  /// The size a link import shows while it comes in: nothing is fetched
  /// before the backend (D-18), so every link counts as one small file.
  static const linkBytes = 850 * 1024;

  /// Whether [text] is a web link ClassMeet can import (http or https, with
  /// a host that has a dot).
  static bool isLink(String text) {
    final uri = Uri.tryParse(text.trim());
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.contains('.');
  }

  /// "docs.google.com · week-3-notes": the row name of a link import.
  static String linkNameOf(String link) {
    final uri = Uri.parse(link.trim());
    final last = uri.pathSegments.where((s) => s.isNotEmpty).lastOrNull;
    return last == null ? uri.host : '${uri.host} · $last';
  }

  /// "Import from a link" (GAP-13): the link comes in like a file, under
  /// "Uploads".
  void importLink(String link) => startUpload(linkNameOf(link), linkBytes);

  /// Adds a row for [fileName] and starts its upload, with [source] as the
  /// tile to show as used. What the pickers call.
  void startUpload(
    String fileName,
    int totalBytes, {
    AddReviewerSource? source,
  }) {
    final id = _nextId++;
    state = state.copyWith(
      source: source,
      uploads: [
        ...state.uploads,
        UploadEntry(
          id: id,
          item: UploadItem(fileName: fileName, totalBytes: totalBytes),
        ),
      ],
    );
    _listen(id);
  }

  /// Starts (or restarts) the upload of the row [id].
  void _listen(int id) {
    final entry = _entry(id);
    if (entry == null) return;
    final Stream<UploadItem> stream;
    try {
      stream = ref
          .read(materialRepositoryProvider)
          .upload(entry.fileName, entry.item.totalBytes);
    } on Object {
      _fail(id);
      return;
    }
    _subscriptions[id] = stream.listen(
      (item) => _change(id, (e) => e.copyWith(item: item)),
      onError: (Object error, StackTrace stack) => _fail(id),
      onDone: () => _ended(id),
      cancelOnError: true,
    );
  }

  UploadEntry? _entry(int id) {
    for (final e in state.uploads) {
      if (e.id == id) return e;
    }
    return null;
  }

  void _change(int id, UploadEntry Function(UploadEntry) change) {
    if (!ref.mounted || _entry(id) == null) return;
    state = state.copyWith(
      uploads: [for (final e in state.uploads) e.id == id ? change(e) : e],
    );
  }

  /// The upload of the row [id] broke off: the row says so, and "Couldn't
  /// import the file" (CS12) shows.
  void _fail(int id) {
    _subscriptions.remove(id);
    if (!ref.mounted || _entry(id) == null) return;
    state = state.copyWith(
      uploads: [
        for (final e in state.uploads)
          e.id == id ? e.copyWith(failed: true) : e,
      ],
      interrupted: true,
    );
  }

  /// The stream closed: a file that is not complete by now broke off.
  void _ended(int id) {
    _subscriptions.remove(id);
    final entry = _entry(id);
    if (entry != null && entry.isUploading) _fail(id);
  }

  /// Cancels the upload of the row [id] (✕ on a file going up) or drops a
  /// finished or failed one (trash, ✕).
  void remove(int id) {
    final subscription = _subscriptions.remove(id);
    if (subscription != null) unawaited(subscription.cancel());
    state = state.copyWith(
      uploads: [
        for (final e in state.uploads)
          if (e.id != id) e,
      ],
    );
  }

  /// Uploads the failed row [id] again from the start.
  void retry(int id) {
    final entry = _entry(id);
    if (entry == null || !entry.failed) return;
    _change(
      id,
      (e) => e.copyWith(
        item: UploadItem(fileName: e.fileName, totalBytes: e.item.totalBytes),
        failed: false,
      ),
    );
    _listen(id);
  }

  /// "Try again" on "Couldn't import the file" (CS12): uploads every failed
  /// file again and goes back to the page.
  void retryFailed() {
    state = state.copyWith(interrupted: false);
    for (final entry in state.failedUploads) {
      retry(entry.id);
    }
  }

  /// Back on "Couldn't import the file" (CS12): the page again, with the
  /// failed rows and their Retry.
  void dismissInterruption() {
    state = state.copyWith(interrupted: false);
  }

  /// "Just had class?" toggle. Not acted on yet (GAP-31).
  void setRecapQuiz(bool on) {
    state = state.copyWith(recapQuiz: on);
  }

  /// "When would you like to review?". Not acted on yet (GAP-31).
  void setTiming(ReviewTiming timing) {
    state = state.copyWith(timing: timing);
  }

  /// Creates the reviewer from the finished files in the class of "Save to",
  /// titled by [reviewerTitleFrom], and returns it; the screen then opens it.
  /// Returns null when Continue is not allowed ([AddReviewerState.canContinue]:
  /// no finished file, no class, a create already running or done) and when
  /// the write failed, which sets [AddReviewerState.createFailed] and leaves
  /// Continue usable. A late answer is dropped if the provider is gone, which
  /// cannot happen before the write is done: the provider is kept alive.
  Future<StudyMaterial?> create() async {
    final current = state;
    final studyClass = current.selectedClass;
    if (!current.canContinue || studyClass == null) return null;

    final uploads = current.finishedItems;
    final keepAlive = ref.keepAlive();
    state = current.copyWith(creating: true, createFailed: false);
    try {
      final material = await ref
          .read(materialRepositoryProvider)
          .createReviewer(
            classId: studyClass.id,
            title: reviewerTitleFrom(uploads),
            uploads: uploads,
          );
      if (!ref.mounted) return null;
      // The lists that now hold it: the class (85) and My Materials (92).
      ref.invalidate(courseProvider(studyClass.id));
      ref.invalidate(courseReviewersProvider(studyClass.id));
      invalidateStudyMaterials(ref.invalidate);
      state = state.copyWith(creating: false, created: material);
      return material;
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(creating: false, createFailed: true);
      }
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

final addReviewerControllerProvider =
    NotifierProvider.autoDispose<AddReviewerController, AddReviewerState>(
      AddReviewerController.new,
    );
