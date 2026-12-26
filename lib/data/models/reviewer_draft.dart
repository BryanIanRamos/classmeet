import 'reader.dart';
import 'styled_text.dart';

/// Something the student puts between the notes of a reviewer section: a
/// [ReviewerPhoto] (D-42) or a [ReviewerCode] block (D-50).
sealed class ReviewerInsert {
  const ReviewerInsert();

  /// Nothing in it: a code block with no code. Saving leaves it out.
  bool get isBlank;
}

/// A photo the student adds to a reviewer section (D-42): the picked file
/// on this device, or an `assets/` path for the samples.
final class ReviewerPhoto extends ReviewerInsert {
  const ReviewerPhoto(this.path);

  final String path;

  @override
  bool get isBlank => false;
}

/// A block of code the student adds to a reviewer section (D-50): the code
/// and its [language] name (`python`, `javascript`, `java`, `c`, `cpp`, or
/// empty for none), shown in the reader as a code block. Display only.
final class ReviewerCode extends ReviewerInsert {
  const ReviewerCode({this.code = '', this.language = ''});

  final String code;
  final String language;

  @override
  bool get isBlank => code.trim().isEmpty;

  ReviewerCode copyWith({String? code, String? language}) => ReviewerCode(
    code: code ?? this.code,
    language: language ?? this.language,
  );
}

/// A section of a reviewer the student writes (D-41): a [heading], then its
/// notes, which may be styled and hold photos (D-42) and code (D-50).
///
/// The notes are [notes] blocks with an insert (a photo or a code block)
/// between each two: `notes[0]`, `inserts[0]`, `notes[1]`, …, the last block
/// after the last insert, so there is always one more block than inserts (a
/// block may be empty). In each block blank lines split the paragraphs.
final class ReviewerSectionDraft {
  const ReviewerSectionDraft({
    this.heading = '',
    this.notes = const [StyledText()],
    this.inserts = const [],
  });

  /// The section as the reader serves it, back in the editor: its
  /// paragraphs as blocks around the photos and code blocks, with their
  /// styles. Where a photo and a code block share a place, the photo comes
  /// first, as the reader shows them.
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
    // Photos before code at the same place; a stable sort keeps each
    // list's own order.
    final placed = <(int, ReviewerInsert)>[
      for (final p in section.photos) (p.after, ReviewerPhoto(p.path)),
      for (final c in section.codes)
        (c.after, ReviewerCode(code: c.code, language: c.language)),
    ];
    final order = [for (var i = 0; i < placed.length; i++) i]
      ..sort((a, b) {
        final byPlace = placed[a].$1.compareTo(placed[b].$1);
        return byPlace != 0 ? byPlace : a.compareTo(b);
      });
    final notes = <StyledText>[];
    final inserts = <ReviewerInsert>[];
    var from = 0;
    for (final i in order) {
      final to = placed[i].$1.clamp(from, paragraphs.length);
      notes.add(block(from, to));
      inserts.add(placed[i].$2);
      from = to;
    }
    notes.add(block(from, paragraphs.length));
    return ReviewerSectionDraft(
      heading: section.title,
      notes: notes,
      inserts: inserts,
    );
  }

  final String heading;
  final List<StyledText> notes;
  final List<ReviewerInsert> inserts;

  /// The photos among the [inserts], in order.
  List<ReviewerPhoto> get photos => [...inserts.whereType<ReviewerPhoto>()];

  /// The code blocks among the [inserts], in order.
  List<ReviewerCode> get codes => [...inserts.whereType<ReviewerCode>()];

  /// The most photos a section holds.
  static const maxPhotos = 10;

  /// The most code blocks a section holds.
  static const maxCodes = 10;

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

  /// Nothing written in it, no photo and no code.
  bool get isBlank =>
      heading.trim().isEmpty &&
      inserts.every((i) => i.isBlank) &&
      notes.every((n) => n.isBlank);

  /// Another photo fits ([maxPhotos]).
  bool get canAddPhoto => photos.length < maxPhotos;

  /// Another code block fits ([maxCodes]).
  bool get canAddCode => codes.length < maxCodes;

  /// The section with [insert] at [at] in block [block] (the end of the last
  /// block when not given): the block is cut there, the insert goes between
  /// its two halves and the white space at the cut is dropped.
  ReviewerSectionDraft withInsert(
    ReviewerInsert insert, {
    int? block,
    int? at,
  }) {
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
      inserts: [...inserts.take(index), insert, ...inserts.skip(index)],
    );
  }

  /// The section without insert [index]: the blocks before and after it
  /// become one, a blank line apart.
  ReviewerSectionDraft withoutInsert(int index) {
    if (index < 0 || index >= inserts.length) return this;
    final joined = StyledText.join(
      [notes[index], notes[index + 1]].where((n) => !n.isBlank),
      ReaderSection.paragraphBreak,
    );
    return copyWith(
      notes: [...notes.take(index), joined, ...notes.skip(index + 2)],
      inserts: [...inserts.take(index), ...inserts.skip(index + 1)],
    );
  }

  /// The section with insert [index] replaced by [insert] (a code block's
  /// new code or language).
  ReviewerSectionDraft withInsertAt(int index, ReviewerInsert insert) {
    if (index < 0 || index >= inserts.length) return this;
    return copyWith(
      inserts: [...inserts.take(index), insert, ...inserts.skip(index + 1)],
    );
  }

  ReviewerSectionDraft copyWith({
    String? heading,
    List<StyledText>? notes,
    List<ReviewerInsert>? inserts,
  }) => ReviewerSectionDraft(
    heading: heading ?? this.heading,
    notes: notes ?? this.notes,
    inserts: inserts ?? this.inserts,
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
  /// [defaultHeadingOf] its number. Each photo and code block sits after
  /// the paragraphs of the blocks before it (an empty code block is left
  /// out); the styles count in the section's text.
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
    final codes = <ReaderCode>[];
    for (final (b, block) in section.notes.indexed) {
      paragraphs.addAll(block.paragraphs);
      if (b < section.inserts.length) {
        final after = paragraphs.length;
        switch (section.inserts[b]) {
          case ReviewerPhoto(:final path):
            photos.add(ReaderPhoto(path: path, after: after));
          case ReviewerCode(:final code, :final language)
              when code.trim().isNotEmpty:
            codes.add(ReaderCode(code: code, language: language, after: after));
          case ReviewerCode():
          // A code block with no code is left out.
        }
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
      codes: codes,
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
