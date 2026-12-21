import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/styled_text.dart';
import 'note_styles.dart';

/// One paragraph of a reviewer in Read mode (frame 87): B3 grey text whose
/// sentences can be tapped to pick them.
///
/// Ranges ([highlights], [selected], the tapped sentence) count in the whole
/// section's text (`ReaderSection.text`); [offset] is where this paragraph
/// starts in it.
///
/// - Highlighted text has a Plume-50 background. A paragraph that is
///   highlighted from end to end gets it as a full-width band, as frame 87
///   draws its highlighted line.
/// - The [selected] sentence, when it is in this paragraph, moves onto its own
///   full-width Plume-50 band with the [toolbar] 4 above it; the sentences
///   before and after it stay paragraphs of their own, 8 apart. Frame 87 puts
///   the toolbar in the text column (it pushes the text down) rather than over
///   it.
/// - Tapping a sentence calls [onSentenceTap] with its range (without the
///   space after it).
/// - [styles] (a written reviewer's bold, italic, colour and size, D-42)
///   count in the section's text too; [NoteStyles] draws them. A highlight
///   or a picked sentence keeps them.
class ReaderParagraph extends StatefulWidget {
  const ReaderParagraph({
    super.key,
    required this.text,
    required this.offset,
    required this.onSentenceTap,
    this.highlights = const [],
    this.selected,
    this.toolbar,
    this.styles = const [],
  });

  final String text;
  final int offset;
  final List<TextRange> highlights;
  final List<StyleRun> styles;
  final TextRange? selected;
  final ValueChanged<TextRange> onSentenceTap;

  /// Shown above the [selected] sentence.
  final Widget? toolbar;

  /// Space between the toolbar and the sentence it acts on.
  static const toolbarGap = AppSpacing.xxs;

  /// Space between the parts of a paragraph split around a picked sentence:
  /// the paragraph gap of frame 87.
  static const partGap = AppSpacing.xs;

  /// A sentence: from a non-space up to `.`, `!` or `?` (and any closing
  /// quotes or brackets) followed by a space or the end; or the rest of the
  /// text when it has no such ending.
  static final _sentence = RegExp(
    r'\S.*?(?:[.!?]+[)"”’\]]*(?=\s|$)|$)',
    dotAll: true,
  );

  /// The sentences of [text], as ranges in [text].
  static List<TextRange> sentencesOf(String text) => [
    for (final m in _sentence.allMatches(text))
      if (m.end > m.start) TextRange(start: m.start, end: m.end),
  ];

  @override
  State<ReaderParagraph> createState() => _ReaderParagraphState();
}

class _ReaderParagraphState extends State<ReaderParagraph> {
  /// Sentences of the paragraph, in section coordinates.
  late List<TextRange> _sentences;

  /// One tap recognizer per sentence, by the sentence's start.
  final _recognizers = <int, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    _sentences = _sentencesInSection();
  }

  @override
  void didUpdateWidget(ReaderParagraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.offset != widget.offset) {
      _disposeRecognizers();
      _sentences = _sentencesInSection();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    _recognizers.clear();
  }

  List<TextRange> _sentencesInSection() => [
    for (final s in ReaderParagraph.sentencesOf(widget.text))
      TextRange(start: s.start + widget.offset, end: s.end + widget.offset),
  ];

  int get _end => widget.offset + widget.text.length;

  TapGestureRecognizer _recognizerFor(TextRange sentence) =>
      _recognizers.putIfAbsent(
        sentence.start,
        () =>
            TapGestureRecognizer()
              ..onTap = () => widget.onSentenceTap(sentence),
      );

  bool _covered(int start, int end) =>
      widget.highlights.any((h) => h.start <= start && h.end >= end);

  bool _highlightedAt(int index) =>
      widget.highlights.any((h) => h.start <= index && index < h.end);

  TextMarks _marksAt(int index) {
    for (final s in widget.styles) {
      if (s.start <= index && index < s.end) return s.marks;
    }
    return plainMarks;
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final inHere =
        selected != null &&
        selected.start >= widget.offset &&
        selected.end <= _end;
    if (inHere) return _split(context, selected);
    if (widget.text.isNotEmpty && _covered(widget.offset, _end)) {
      return _band(_rich(context, widget.offset, _end, marks: false));
    }
    return _rich(context, widget.offset, _end);
  }

  /// The paragraph around the picked [selected] sentence.
  Widget _split(BuildContext context, TextRange selected) {
    final before = widget.text
        .substring(0, selected.start - widget.offset)
        .trimRight();
    final afterStart = _skipSpaces(selected.end);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (before.isNotEmpty) ...[
          _rich(context, widget.offset, widget.offset + before.length),
          const SizedBox(height: ReaderParagraph.partGap),
        ],
        ?widget.toolbar,
        if (widget.toolbar != null)
          const SizedBox(height: ReaderParagraph.toolbarGap),
        _band(_rich(context, selected.start, selected.end, marks: false)),
        if (afterStart < _end) ...[
          const SizedBox(height: ReaderParagraph.partGap),
          _rich(context, afterStart, _end),
        ],
      ],
    );
  }

  int _skipSpaces(int from) {
    var i = from;
    while (i < _end && widget.text[i - widget.offset].trim().isEmpty) {
      i++;
    }
    return i;
  }

  Widget _band(Widget child) => DecoratedBox(
    decoration: const BoxDecoration(color: AppColors.plume50),
    child: child,
  );

  /// The text from [start] to [end] (section coordinates), cut into spans at
  /// every sentence and highlight edge, each span tappable as its sentence.
  /// [marks] false leaves out the highlight backgrounds (inside a band).
  Widget _rich(BuildContext context, int start, int end, {bool marks = true}) {
    final base = AppTypography.b3.copyWith(color: context.colors.textSecondary);
    final edges = <int>{start, end};
    for (final s in _sentences) {
      edges
        ..add(s.start)
        ..add(s.end);
    }
    if (marks) {
      for (final h in widget.highlights) {
        edges
          ..add(h.start)
          ..add(h.end);
      }
    }
    for (final s in widget.styles) {
      edges
        ..add(s.start)
        ..add(s.end);
    }
    final cuts = edges.where((e) => e >= start && e <= end).toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < cuts.length - 1; i++) {
      final a = cuts[i];
      final b = cuts[i + 1];
      if (b <= a) continue;
      final sentence = _sentences
          .where((s) => s.start <= a && a < s.end)
          .firstOrNull;
      final look = NoteStyles.of(_marksAt(a));
      final highlighted = marks && _highlightedAt(a);
      spans.add(
        TextSpan(
          text: widget.text.substring(a - widget.offset, b - widget.offset),
          style: highlighted
              ? (look ?? const TextStyle()).copyWith(
                  backgroundColor: AppColors.plume50,
                )
              : look,
          recognizer: sentence == null ? null : _recognizerFor(sentence),
        ),
      );
    }
    return Text.rich(TextSpan(style: base, children: spans));
  }
}
