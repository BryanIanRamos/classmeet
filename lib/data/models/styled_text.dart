/// Colour of a stretch of written notes (D-42). The reader and the editor
/// turn each into a palette colour; [plain] is the text's own colour.
enum TextTint {
  plain('Default'),
  red('Red'),
  orange('Orange'),
  green('Green'),
  blue('Blue'),
  teal('Teal');

  const TextTint(this.label);
  final String label;
}

/// Size of a stretch of written notes (D-42): three steps around the
/// reader's body text, so a page never outgrows a small phone.
enum TextSize {
  small('Small'),
  normal('Normal'),
  large('Large');

  const TextSize(this.label);
  final String label;
}

/// How a stretch of written notes looks (D-42). A record, so two marks with
/// the same values are equal.
typedef TextMarks = ({bool bold, bool italic, TextTint tint, TextSize size});

/// Text with no marks.
const TextMarks plainMarks = (
  bold: false,
  italic: false,
  tint: TextTint.plain,
  size: TextSize.normal,
);

extension TextMarksEdit on TextMarks {
  bool get isPlain => this == plainMarks;

  TextMarks copyWith({
    bool? bold,
    bool? italic,
    TextTint? tint,
    TextSize? size,
  }) => (
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    tint: tint ?? this.tint,
    size: size ?? this.size,
  );
}

/// The characters [start] up to [end] of a text, and how they look.
final class StyleRun {
  const StyleRun({required this.start, required this.end, required this.marks});

  final int start;
  final int end;
  final TextMarks marks;

  StyleRun copyWith({int? start, int? end, TextMarks? marks}) => StyleRun(
    start: start ?? this.start,
    end: end ?? this.end,
    marks: marks ?? this.marks,
  );
}

/// Notes with bold, italic, coloured or resized parts (D-42).
///
/// [runs] say how parts of [text] look: in order, apart, inside the text,
/// none empty and none plain. Text outside every run is plain. The
/// constructor trusts what it is given; [StyledText.fromMarks] and every
/// edit here keep the runs in that shape, with neighbours that look alike
/// joined.
final class StyledText {
  const StyledText([this.text = '', this.runs = const []]);

  /// [text] with [marks] for each of its characters.
  factory StyledText.fromMarks(String text, List<TextMarks> marks) {
    assert(marks.length == text.length, 'one mark per character');
    final runs = <StyleRun>[];
    var start = 0;
    for (var i = 1; i <= marks.length; i++) {
      if (i < marks.length && marks[i] == marks[start]) continue;
      if (!marks[start].isPlain) {
        runs.add(StyleRun(start: start, end: i, marks: marks[start]));
      }
      start = i;
    }
    return StyledText(text, runs);
  }

  final String text;
  final List<StyleRun> runs;

  /// Blank lines split paragraphs.
  static final _paragraphBreak = RegExp(r'\n\s*\n');

  int get length => text.length;
  bool get isEmpty => text.isEmpty;

  /// Nothing but white space.
  bool get isBlank => text.trim().isEmpty;

  /// The marks of each character.
  List<TextMarks> get marks {
    final marks = List<TextMarks>.filled(text.length, plainMarks);
    for (final r in runs) {
      marks.fillRange(r.start, r.end, r.marks);
    }
    return marks;
  }

  /// How the character at [index] looks (plain outside the text).
  TextMarks marksAt(int index) {
    for (final r in runs) {
      if (r.start <= index && index < r.end) return r.marks;
    }
    return plainMarks;
  }

  /// The characters from [start] up to [end] (the end of the text when
  /// null), with their marks.
  StyledText slice(int start, [int? end]) {
    final stop = end ?? text.length;
    return StyledText(text.substring(start, stop), [
      for (final r in runs)
        if (r.end > start && r.start < stop)
          r.copyWith(
            start: (r.start < start ? start : r.start) - start,
            end: (r.end > stop ? stop : r.end) - start,
          ),
    ]);
  }

  /// This text, then [other].
  StyledText operator +(StyledText other) {
    if (other.isEmpty) return this;
    if (isEmpty) return other;
    return StyledText.fromMarks(text + other.text, [...marks, ...other.marks]);
  }

  /// [parts] one after another, with plain [separator] between them.
  static StyledText join(Iterable<StyledText> parts, String separator) {
    var joined = const StyledText();
    var first = true;
    for (final part in parts) {
      joined = first ? part : joined + StyledText(separator) + part;
      first = false;
    }
    return joined;
  }

  /// The characters from [start] up to [end] replaced by [text], which looks
  /// like [marks].
  StyledText replace(
    int start,
    int end,
    String text, [
    TextMarks marks = plainMarks,
  ]) =>
      slice(0, start) +
      StyledText.fromMarks(text, List.filled(text.length, marks)) +
      slice(end);

  /// Gives [change] the marks of the characters from [start] up to [end]
  /// and keeps what it returns.
  StyledText restyle(
    int start,
    int end,
    TextMarks Function(TextMarks marks) change,
  ) {
    if (start >= end) return this;
    final marks = this.marks;
    for (var i = start; i < end; i++) {
      marks[i] = change(marks[i]);
    }
    return StyledText.fromMarks(text, marks);
  }

  /// Without the white space at the start.
  StyledText trimLeft() =>
      slice(text.length - text.trimLeft().length, text.length);

  /// Without the white space at the end.
  StyledText trimRight() => slice(0, text.trimRight().length);

  StyledText trim() => trimLeft().trimRight();

  /// The paragraphs: split at blank lines, trimmed, empty ones left out.
  /// Single line breaks stay inside a paragraph.
  List<StyledText> get paragraphs {
    final parts = <StyledText>[];
    var start = 0;
    for (final m in _paragraphBreak.allMatches(text)) {
      parts.add(slice(start, m.start).trim());
      start = m.end;
    }
    parts.add(slice(start).trim());
    return [
      for (final p in parts)
        if (!p.isEmpty) p,
    ];
  }

  StyledText copyWith({String? text, List<StyleRun>? runs}) =>
      StyledText(text ?? this.text, runs ?? this.runs);
}
