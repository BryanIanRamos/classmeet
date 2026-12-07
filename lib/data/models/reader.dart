/// Language of an AI explanation (91).
enum ExplainLanguage {
  english('English'),
  tagalog('Tagalog'),
  taglish('Taglish');

  const ExplainLanguage(this.label);
  final String label;
}

/// Playback speed chips in the listen tab (89).
enum PlaybackSpeed {
  x075('0.75x', 0.75),
  x1('1x', 1),
  x125('1.25x', 1.25),
  x15('1.5x', 1.5);

  const PlaybackSpeed(this.label, this.factor);
  final String label;
  final double factor;
}

/// Floating toolbar actions over a selected sentence (87).
enum ExplainAction {
  explain('Explain'),
  example('Example'),
  quizMe('Quiz me'),
  highlight('Highlight');

  const ExplainAction(this.label);
  final String label;
}

/// A numbered section of a reviewer, e.g. "1.1 What is a computer?" (87).
final class ReaderSection {
  const ReaderSection({
    required this.id,
    required this.materialId,
    required this.number,
    required this.title,
    this.paragraphs = const [],
  });

  final String id;
  final String materialId;
  final String number;
  final String title;
  final List<String> paragraphs;

  /// Between two paragraphs in [text].
  static const paragraphBreak = '\n\n';

  /// The paragraphs as one string, a blank line apart: what the offsets of a
  /// [Highlight] in this section count in.
  String get text => paragraphs.join(paragraphBreak);

  ReaderSection copyWith({
    String? id,
    String? materialId,
    String? number,
    String? title,
    List<String>? paragraphs,
  }) => ReaderSection(
    id: id ?? this.id,
    materialId: materialId ?? this.materialId,
    number: number ?? this.number,
    title: title ?? this.title,
    paragraphs: paragraphs ?? this.paragraphs,
  );
}

/// A highlighted range inside a section (87): [start] and [end] are offsets
/// in [ReaderSection.text].
final class Highlight {
  const Highlight({
    required this.id,
    required this.materialId,
    required this.sectionId,
    required this.start,
    required this.end,
    required this.text,
  });

  final String id;
  final String materialId;
  final String sectionId;
  final int start;
  final int end;
  final String text;

  Highlight copyWith({
    String? id,
    String? materialId,
    String? sectionId,
    int? start,
    int? end,
    String? text,
  }) => Highlight(
    id: id ?? this.id,
    materialId: materialId ?? this.materialId,
    sectionId: sectionId ?? this.sectionId,
    start: start ?? this.start,
    end: end ?? this.end,
    text: text ?? this.text,
  );
}

/// A node of the mind map, e.g. "Computer" with Input/Process/Output/Storage (88).
/// A branch's [caption] is the grey line under it in the mind map view (CS9:
/// "07 · Application" / "Services an app uses").
final class MindMapNode {
  const MindMapNode({
    required this.id,
    required this.label,
    this.caption,
    this.children = const [],
  });

  final String id;
  final String label;
  final String? caption;
  final List<MindMapNode> children;

  MindMapNode copyWith({
    String? id,
    String? label,
    String? caption,
    List<MindMapNode>? children,
  }) => MindMapNode(
    id: id ?? this.id,
    label: label ?? this.label,
    caption: caption ?? this.caption,
    children: children ?? this.children,
  );
}

/// The mind map of a material: drawn in the reader's Visual tab (88), and
/// listed branch by branch in the mind map view (CS9).
final class MindMap {
  const MindMap({
    required this.materialId,
    required this.root,
    this.summary = '',
    this.caption = '',
    this.topic = '',
    this.description = '',
  });

  final String materialId;
  final MindMapNode root;

  /// The eyebrow of the mind map view's card, e.g. "NETWORKING" (CS9).
  final String topic;

  /// The body of that card, e.g. "Seven layers explain how information moves
  /// through a network." (CS9).
  final String description;

  /// The card under the map: its bold line, e.g. "Input → Process → Output".
  final String summary;

  /// The card's grey line, e.g. "This diagram summarizes the core concepts
  /// from your reviewer."
  final String caption;

  MindMap copyWith({
    String? materialId,
    MindMapNode? root,
    String? summary,
    String? caption,
    String? topic,
    String? description,
  }) => MindMap(
    materialId: materialId ?? this.materialId,
    root: root ?? this.root,
    summary: summary ?? this.summary,
    caption: caption ?? this.caption,
    topic: topic ?? this.topic,
    description: description ?? this.description,
  );
}

/// One sentence of the listen-tab transcript (89).
final class TranscriptSentence {
  const TranscriptSentence({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;
  final Duration start;
  final Duration end;

  TranscriptSentence copyWith({String? text, Duration? start, Duration? end}) =>
      TranscriptSentence(
        text: text ?? this.text,
        start: start ?? this.start,
        end: end ?? this.end,
      );
}

/// Transcript of a material for the listen tab (89).
final class Transcript {
  const Transcript({
    required this.materialId,
    required this.total,
    this.sentences = const [],
  });

  final String materialId;
  final Duration total;
  final List<TranscriptSentence> sentences;

  Transcript copyWith({
    String? materialId,
    Duration? total,
    List<TranscriptSentence>? sentences,
  }) => Transcript(
    materialId: materialId ?? this.materialId,
    total: total ?? this.total,
    sentences: sentences ?? this.sentences,
  );
}

/// An AI explanation shown in the explain sheet (91).
final class Explanation {
  const Explanation({
    required this.text,
    this.language = ExplainLanguage.english,
    this.talonCost = 1,
    required this.sourceLabel,
  });

  final String text;
  final ExplainLanguage language;
  final int talonCost;

  /// e.g. "Based on your Week 1: Computer Basics Reviewer".
  final String sourceLabel;

  Explanation copyWith({
    String? text,
    ExplainLanguage? language,
    int? talonCost,
    String? sourceLabel,
  }) => Explanation(
    text: text ?? this.text,
    language: language ?? this.language,
    talonCost: talonCost ?? this.talonCost,
    sourceLabel: sourceLabel ?? this.sourceLabel,
  );
}
