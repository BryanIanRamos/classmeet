import 'reader.dart';

/// A section of a reviewer the student writes (D-41): a [heading] and its
/// [body], where blank lines split the paragraphs.
final class ReviewerSectionDraft {
  const ReviewerSectionDraft({this.heading = '', this.body = ''});

  /// The section as the reader serves it, back in the editor.
  factory ReviewerSectionDraft.fromSection(ReaderSection section) =>
      ReviewerSectionDraft(
        heading: section.title,
        body: section.paragraphs.join(ReaderSection.paragraphBreak),
      );

  final String heading;
  final String body;

  static final _paragraphBreak = RegExp(r'\n\s*\n');

  /// The body's paragraphs: split at blank lines, trimmed, empty ones left
  /// out. Single line breaks stay inside a paragraph.
  List<String> get paragraphs => [
    for (final part in body.split(_paragraphBreak))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  /// Nothing written in it.
  bool get isBlank => heading.trim().isEmpty && body.trim().isEmpty;

  ReviewerSectionDraft copyWith({String? heading, String? body}) =>
      ReviewerSectionDraft(
        heading: heading ?? this.heading,
        body: body ?? this.body,
      );
}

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

  /// A title, a class and some text to read.
  bool get isComplete =>
      title.trim().isNotEmpty &&
      classId != null &&
      filledSections.any((s) => s.paragraphs.isNotEmpty);

  /// The kept sections as the reader serves them for [materialId]:
  /// numbered from 1, ids "materialId-s1", …, a missing heading
  /// [defaultHeadingOf] its number.
  List<ReaderSection> toSections(String materialId) => [
    for (final (i, s) in filledSections.indexed)
      ReaderSection(
        id: '$materialId-s${i + 1}',
        materialId: materialId,
        number: '${i + 1}',
        title: s.heading.trim().isEmpty
            ? defaultHeadingOf(i + 1)
            : s.heading.trim(),
        paragraphs: s.paragraphs,
      ),
  ];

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
