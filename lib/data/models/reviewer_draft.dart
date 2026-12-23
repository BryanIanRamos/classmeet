import 'reader.dart';
import 'styled_text.dart';

/// A photo the student adds to a reviewer section (D-42): the picked file
/// on this device, or an `assets/` path for the samples.
final class ReviewerPhoto {
  const ReviewerPhoto(this.path);

  final String path;
}

/// A section of a reviewer the student writes (D-41): a [heading], then its
/// notes, which may be styled and hold photos (D-42).
///
/// The notes are [notes] blocks with a photo between each two:
/// `notes[0]`, `photos[0]`, `notes[1]`, …, the last block after the last
/// photo, so there is always one more block than photos (a block may be
/// empty). In each block blank lines split the paragraphs.
final class ReviewerSectionDraft {
  const ReviewerSectionDraft({
    this.heading = '',
    this.notes = const [StyledText()],
    this.photos = const [],
  });

  /// The section as the reader serves it, back in the editor: its
  /// paragraphs as blocks around the photos, with their styles.
  factory ReviewerSectionDraft.fromSection(ReaderSection section) {
    final text = section.styledText;
    final paragraphs = section.paragraphs;
    final starts = <int>[];
    var offset = 0;
    for (final p in paragraphs) {
      starts.add(offset);
      offset += p.length + ReaderSection.paragraphBreak.length;
    }
    // The block of the paragraphs from [from] up to [to].
    StyledText block(int from, int to) => from >= to
        ? const StyledText()
        : text.slice(starts[from], starts[to - 1] + paragraphs[to - 1].length);
    final photos = [...section.photos]
      ..sort((a, b) => a.after.compareTo(b.after));
    final notes = <StyledText>[];
    var from = 0;
    for (final photo in photos) {
      final to = photo.after.clamp(from, paragraphs.length);
      notes.add(block(from, to));
      from = to;
    }
    notes.add(block(from, paragraphs.length));
    return ReviewerSectionDraft(
      heading: section.title,
      notes: notes,
      photos: [for (final p in photos) ReviewerPhoto(p.path)],
    );
  }

  final String heading;
  final List<StyledText> notes;
  final List<ReviewerPhoto> photos;

  /// The most photos a section holds.
  static const maxPhotos = 10;

  /// The notes as plain text, the blocks a blank line apart.
  String get body => StyledText.join(
    notes.where((n) => !n.isBlank),
    ReaderSection.paragraphBreak,
  ).text;

  /// The paragraphs of every block, in order, with their styles.
  List<StyledText> get styledParagraphs => [
    for (final n in notes) ...n.paragraphs,
  ];

  /// The paragraphs as plain text.
  List<String> get paragraphs => [for (final p in styledParagraphs) p.text];

  /// Nothing written in it and no photo.
  bool get isBlank =>
      heading.trim().isEmpty && photos.isEmpty && notes.every((n) => n.isBlank);

  /// Another photo fits ([maxPhotos]).
  bool get canAddPhoto => photos.length < maxPhotos;

  /// The section with [photo] at [at] in block [block] (the end of the last
  /// block when not given): the block is cut there, the photo goes between
  /// its two halves and the white space at the cut is dropped.
  ReviewerSectionDraft withPhoto(ReviewerPhoto photo, {int? block, int? at}) {
    final index = (block ?? notes.length - 1).clamp(0, notes.length - 1);
    final cut = notes[index];
    final offset = (at ?? cut.length).clamp(0, cut.length);
    return copyWith(
      notes: [
        ...notes.take(index),
        cut.slice(0, offset).trimRight(),
        cut.slice(offset).trimLeft(),
        ...notes.skip(index + 1),
      ],
      photos: [...photos.take(index), photo, ...photos.skip(index)],
    );
  }

  /// The section without photo [index]: the blocks before and after it
  /// become one, a blank line apart.
  ReviewerSectionDraft withoutPhoto(int index) {
    if (index < 0 || index >= photos.length) return this;
    final joined = StyledText.join(
      [notes[index], notes[index + 1]].where((n) => !n.isBlank),
      ReaderSection.paragraphBreak,
    );
    return copyWith(
      notes: [...notes.take(index), joined, ...notes.skip(index + 2)],
      photos: [...photos.take(index), ...photos.skip(index + 1)],
    );
  }

  ReviewerSectionDraft copyWith({
    String? heading,
    List<StyledText>? notes,
    List<ReviewerPhoto>? photos,
  }) => ReviewerSectionDraft(
    heading: heading ?? this.heading,
    notes: notes ?? this.notes,
    photos: photos ?? this.photos,
  );
}

/// What a reviewer needs before it can be saved (D-41).
enum ReviewerDraftField { title, classId, notes }

/// A reviewer as the student writes it (D-41): a [title], the class it is
/// saved to and its [sections], in order.
final class ReviewerDraft {
  const ReviewerDraft({
    this.title = '',
    this.classId,
    this.sections = const [ReviewerSectionDraft()],
  });

  final String title;
  final String? classId;
  final List<ReviewerSectionDraft> sections;

  /// The most sections a written reviewer holds.
  static const maxSections = 30;

  /// What a section with no heading is called in the reader ("Section 2").
  static String defaultHeadingOf(int number) => 'Section $number';

  /// The sections that are kept: blank ones are left out.
  List<ReviewerSectionDraft> get filledSections => [
    for (final s in sections)
      if (!s.isBlank) s,
  ];

  /// What is still missing, in the order the page shows it: a title, a
  /// class, some text to read.
  List<ReviewerDraftField> get missing => [
    if (title.trim().isEmpty) ReviewerDraftField.title,
    if (classId == null) ReviewerDraftField.classId,
    if (!filledSections.any((s) => s.paragraphs.isNotEmpty))
      ReviewerDraftField.notes,
  ];

  /// A title, a class and some text to read.
  bool get isComplete => missing.isEmpty;

  /// The kept sections as the reader serves them for [materialId]:
  /// numbered from 1, ids "materialId-s1", …, a missing heading
  /// [defaultHeadingOf] its number. Each photo sits after the paragraphs
  /// of the blocks before it; the styles count in the section's text.
  List<ReaderSection> toSections(String materialId) => [
    for (final (i, s) in filledSections.indexed) _toSection(materialId, i, s),
  ];

  static ReaderSection _toSection(
    String materialId,
    int index,
    ReviewerSectionDraft section,
  ) {
    final paragraphs = <StyledText>[];
    final photos = <ReaderPhoto>[];
    for (final (b, block) in section.notes.indexed) {
      paragraphs.addAll(block.paragraphs);
      if (b < section.photos.length) {
        photos.add(
          ReaderPhoto(path: section.photos[b].path, after: paragraphs.length),
        );
      }
    }
    final text = StyledText.join(paragraphs, ReaderSection.paragraphBreak);
    return ReaderSection(
      id: '$materialId-s${index + 1}',
      materialId: materialId,
      number: '${index + 1}',
      title: section.heading.trim().isEmpty
          ? defaultHeadingOf(index + 1)
          : section.heading.trim(),
      paragraphs: [for (final p in paragraphs) p.text],
      styles: text.runs,
      photos: photos,
    );
  }

  ReviewerDraft copyWith({
    String? title,
    String? classId,
    List<ReviewerSectionDraft>? sections,
  }) => ReviewerDraft(
    title: title ?? this.title,
    classId: classId ?? this.classId,
    sections: sections ?? this.sections,
  );
}
