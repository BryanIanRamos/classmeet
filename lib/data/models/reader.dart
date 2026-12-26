import 'styled_text.dart';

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

/// A photo in a written reviewer (D-42), shown after the first [after]
/// paragraphs of its section (0: before them all).
///
/// [path] is the picked file on this device, or an `assets/` path for the
/// samples. Nothing uploads it yet: storage comes with the backend (D-18).
final class ReaderPhoto {
  const ReaderPhoto({required this.path, this.after = 0});

  final String path;
  final int after;

  ReaderPhoto copyWith({String? path, int? after}) =>
      ReaderPhoto(path: path ?? this.path, after: after ?? this.after);
}

/// A block of code in a reviewer (D-50), shown after the first [after]
/// paragraphs of its section (0: before them all). Display only: nothing
/// runs it.
///
/// [language] is a name such as `python`, `javascript`, `java`, `c` or
/// `cpp`, as a backend would send it; an unknown or empty name shows the
/// code without colours.
final class ReaderCode {
  const ReaderCode({required this.code, this.language = '', this.after = 0});

  final String code;
  final String language;
  final int after;

  ReaderCode copyWith({String? code, String? language, int? after}) =>
      ReaderCode(
        code: code ?? this.code,
        language: language ?? this.language,
        after: after ?? this.after,
      );
}

/// A numbered section of a reviewer, e.g. "1.1 What is a computer?" (87).
///
/// A written reviewer (D-41) can style its text and hold photos (D-42):
/// [styles] count in [text] like a [Highlight], and [photos] sit between
/// the paragraphs, in order. The paragraphs stay plain text, so reading,
/// listening and explaining work the same on every reviewer.
///
/// [codes] (D-50) sit between the paragraphs too, in order; where a photo
/// and a code block share a place, the photo comes first. Code is not part
/// of [text]: highlights, Listen and Explain never see it.
final class ReaderSection {
  const ReaderSection({
    required this.id,
    required this.materialId,
    required this.number,
    required this.title,
    this.paragraphs = const [],
    this.styles = const [],
    this.photos = const [],
    this.codes = const [],
  });

  final String id;
  final String materialId;
  final String number;
  final String title;
  final List<String> paragraphs;
  final List<StyleRun> styles;
  final List<ReaderPhoto> photos;
  final List<ReaderCode> codes;

  /// Between two paragraphs in [text].
  static const paragraphBreak = '\n\n';

  /// The paragraphs as one string, a blank line apart: what the offsets of a
  /// [Highlight] in this section count in.
  String get text => paragraphs.join(paragraphBreak);

  /// [text] with its [styles].
  StyledText get styledText => StyledText(text, styles);

  ReaderSection copyWith({
    String? id,
    String? materialId,
    String? number,
    String? title,
    List<String>? paragraphs,
    List<StyleRun>? styles,
    List<ReaderPhoto>? photos,
    List<ReaderCode>? codes,
  }) => ReaderSection(
    id: id ?? this.id,
    materialId: materialId ?? this.materialId,
    number: number ?? this.number,
    title: title ?? this.title,
    paragraphs: paragraphs ?? this.paragraphs,
    styles: styles ?? this.styles,
    photos: photos ?? this.photos,
    codes: codes ?? this.codes,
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

/// One line of a reviewer's summary (CS10: "The CPU" over "The processor
/// executes the instructions…") or one step of a worked example (CS11:
/// "Input" over "You press a key on the keyboard.").
final class ReaderPoint {
  const ReaderPoint({required this.title, required this.detail});

  final String title;
  final String detail;

  ReaderPoint copyWith({String? title, String? detail}) =>
      ReaderPoint(title: title ?? this.title, detail: detail ?? this.detail);
}

/// A reviewer's summary (CS10, the reader's Summary): an [intro] ("Review the
/// essentials from the Week 1 reviewer.") over its key [points].
final class ReaderSummary {
  const ReaderSummary({
    required this.materialId,
    required this.intro,
    this.points = const [],
  });

  final String materialId;
  final String intro;
  final List<ReaderPoint> points;

  ReaderSummary copyWith({
    String? materialId,
    String? intro,
    List<ReaderPoint>? points,
  }) => ReaderSummary(
    materialId: materialId ?? this.materialId,
    intro: intro ?? this.intro,
    points: points ?? this.points,
  );
}

/// A worked example of a reviewer (CS11): its [title] ("From keystroke to
/// screen"), an [intro], and the [steps] in order (the page numbers them).
final class WorkedExample {
  const WorkedExample({
    required this.materialId,
    required this.title,
    required this.intro,
    this.steps = const [],
  });

  final String materialId;
  final String title;
  final String intro;
  final List<ReaderPoint> steps;

  WorkedExample copyWith({
    String? materialId,
    String? title,
    String? intro,
    List<ReaderPoint>? steps,
  }) => WorkedExample(
    materialId: materialId ?? this.materialId,
    title: title ?? this.title,
    intro: intro ?? this.intro,
    steps: steps ?? this.steps,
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

/// A reviewer's visual summary ("Visual summary ready", CP7): its [title]
/// ("Input → Process → Output"), an [intro] and the connected [ideas]
/// ("Input" over "Keyboard and mouse").
final class VisualSummary {
  const VisualSummary({
    required this.materialId,
    required this.title,
    required this.intro,
    this.ideas = const [],
  });

  final String materialId;
  final String title;
  final String intro;
  final List<ReaderPoint> ideas;

  VisualSummary copyWith({
    String? materialId,
    String? title,
    String? intro,
    List<ReaderPoint>? ideas,
  }) => VisualSummary(
    materialId: materialId ?? this.materialId,
    title: title ?? this.title,
    intro: intro ?? this.intro,
    ideas: ideas ?? this.ideas,
  );
}

/// An explanation the student kept from "Explain simply" (91, "Save to
/// notes"; GAP-30): the [sentence] it explains, in its reviewer
/// [materialId].
final class SavedNote {
  const SavedNote({
    this.id = '',
    required this.materialId,
    required this.sentence,
    required this.text,
    this.language = ExplainLanguage.english,
    required this.savedAt,
  });

  /// Empty until the repository saves it.
  final String id;
  final String materialId;
  final String sentence;

  /// The explanation.
  final String text;
  final ExplainLanguage language;
  final DateTime savedAt;

  SavedNote copyWith({
    String? id,
    String? materialId,
    String? sentence,
    String? text,
    ExplainLanguage? language,
    DateTime? savedAt,
  }) => SavedNote(
    id: id ?? this.id,
    materialId: materialId ?? this.materialId,
    sentence: sentence ?? this.sentence,
    text: text ?? this.text,
    language: language ?? this.language,
    savedAt: savedAt ?? this.savedAt,
  );
}
