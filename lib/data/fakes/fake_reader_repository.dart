import '../models/reader.dart';
import '../repositories/reader_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/reader_samples.dart';

/// In-memory [ReaderRepository]. Content exists for the materials in
/// `sampleSections` and for reviewers written at runtime ([putSections]);
/// any other id throws. Highlights added at runtime are kept for the life of
/// the repository.
final class FakeReaderRepository implements ReaderRepository {
  FakeReaderRepository(this._config);

  final FakeConfig _config;

  final List<Highlight> _highlights = [...sampleHighlights];
  int _nextHighlight = 2;

  final List<SavedNote> _notes = [];
  int _nextNote = 1;

  @override
  Future<List<SavedNote>> fetchNotes(String materialId) => _config.answerList(
    'fetchNotes',
    () => [
      for (final note in _notes.reversed)
        if (note.materialId == materialId) note,
    ],
  );

  @override
  Future<SavedNote> saveNote(SavedNote note) => _config.answer('saveNote', () {
    for (final kept in _notes) {
      if (kept.materialId == note.materialId &&
          kept.sentence == note.sentence &&
          kept.text == note.text) {
        return kept;
      }
    }
    final saved = note.copyWith(id: 'note-${_nextNote++}');
    _notes.add(saved);
    return saved;
  });

  @override
  Future<void> deleteNote(String noteId) => _config.answer(
    'deleteNote',
    () => _notes.removeWhere((n) => n.id == noteId),
  );

  /// Sections of reviewers the student wrote (D-41), and their titles (the
  /// root of their mind map).
  final Map<String, List<ReaderSection>> _written = {};
  final Map<String, String> _writtenLabels = {};

  /// Serves [sections] for [materialId] from now on, titled [label] (a
  /// written reviewer, D-41). Highlights that no longer match their
  /// section's text are dropped. Fake-only.
  void putSections(
    String materialId,
    List<ReaderSection> sections, {
    required String label,
  }) {
    _written[materialId] = List.of(sections);
    _writtenLabels[materialId] = label;
    final texts = {for (final s in sections) s.id: s.text};
    _highlights.removeWhere((h) {
      if (h.materialId != materialId) return false;
      final text = texts[h.sectionId];
      return text == null ||
          h.end > text.length ||
          text.substring(h.start, h.end) != h.text;
    });
  }

  List<ReaderSection> _sections(String materialId) =>
      _written[materialId] ??
      sampleSections[materialId] ??
      (throw RepositoryException('Unknown material "$materialId"'));

  @override
  Future<List<ReaderSection>> fetchSections(String materialId) =>
      _config.answerList('fetchSections', () => List.of(_sections(materialId)));

  @override
  Future<List<Highlight>> fetchHighlights(String materialId) =>
      _config.answerList('fetchHighlights', () {
        _sections(materialId);
        return [
          for (final h in _highlights)
            if (h.materialId == materialId) h,
        ];
      });

  @override
  Future<Highlight> addHighlight(Highlight highlight) =>
      _config.answer('addHighlight', () {
        final sections = _sections(highlight.materialId);
        if (!sections.any((s) => s.id == highlight.sectionId)) {
          throw RepositoryException('Unknown section "${highlight.sectionId}"');
        }
        final saved = highlight.id.isEmpty
            ? highlight.copyWith(id: 'highlight-${_nextHighlight++}')
            : highlight;
        _highlights.add(saved);
        return saved;
      });

  @override
  Future<MindMap> fetchMindMap(String materialId) =>
      _config.answer('fetchMindMap', () => _mindMapFor(materialId));

  MindMap _mindMapFor(String materialId) {
    // The mind-map materials (OSI, Computer Basics) have no sections.
    for (final map in [
      sampleMindMap,
      sampleComputerBasicsMindMap,
      sampleOsiMindMap,
    ]) {
      if (map.materialId == materialId) return map;
    }
    final sections = _sections(materialId);
    return MindMap(
      materialId: materialId,
      root: MindMapNode(
        id: 'root',
        label:
            _writtenLabels[materialId] ??
            sampleMaterialLabels[materialId] ??
            materialId,
        children: [
          for (final s in sections) MindMapNode(id: s.id, label: s.title),
        ],
      ),
      summary: [for (final s in sections) s.title].join(' → '),
      caption:
          'This diagram summarizes the core concepts from your '
          'reviewer.',
    );
  }

  /// Week 1 has the design's summary; another reviewer lists its sections,
  /// each with its first sentence. The empty scenario has no points.
  @override
  Future<ReaderSummary> fetchSummary(String materialId) => _config.answer(
    'fetchSummary',
    () {
      final sections = _sections(materialId);
      if (materialId == sampleWeek1Summary.materialId) {
        return sampleWeek1Summary;
      }
      return ReaderSummary(
        materialId: materialId,
        intro: genericSummaryIntro,
        points: [
          for (final s in sections)
            ReaderPoint(
              title: s.title,
              detail: s.paragraphs.isEmpty
                  ? ''
                  : _firstSentence(s.paragraphs.first),
            ),
        ],
      );
    },
    empty: () {
      _sections(materialId);
      return ReaderSummary(materialId: materialId, intro: genericSummaryIntro);
    },
  );

  /// Only week 1 has a worked example (CS11).
  @override
  Future<WorkedExample?> fetchWorkedExample(String materialId) =>
      _config.answer(
        'fetchWorkedExample',
        () {
          _sections(materialId);
          return materialId == sampleWeek1Example.materialId
              ? sampleWeek1Example
              : null;
        },
        empty: () {
          _sections(materialId);
          return null;
        },
      );

  /// Week 1 has the design's visual summary (CP7); another reviewer's
  /// groups the branches of its mind map, the first three in its title. The
  /// empty scenario has no ideas.
  @override
  Future<VisualSummary> fetchVisualSummary(String materialId) => _config.answer(
    'fetchVisualSummary',
    () {
      if (materialId == sampleWeek1VisualSummary.materialId) {
        _sections(materialId);
        return sampleWeek1VisualSummary;
      }
      final branches = _mindMapFor(materialId).root.children;
      return VisualSummary(
        materialId: materialId,
        title: [for (final b in branches.take(3)) b.label].join(' → '),
        intro: visualSummaryIntro(branches.length),
        ideas: [
          for (final b in branches)
            ReaderPoint(title: b.label, detail: b.caption ?? ''),
        ],
      );
    },
    empty: () {
      final map = _mindMapFor(materialId);
      return VisualSummary(
        materialId: materialId,
        title: map.root.label,
        intro: visualSummaryIntro(0),
      );
    },
  );

  static String _firstSentence(String paragraph) =>
      paragraph.split(RegExp(r'(?<=[.!?])\s+')).first;

  @override
  Future<Transcript> fetchTranscript(String materialId) =>
      _config.answer('fetchTranscript', () {
        final sections = _sections(materialId);
        return buildTranscript(
          materialId,
          sections,
          total: materialId == 'week-1' ? week1AudioLength : null,
        );
      });
}
