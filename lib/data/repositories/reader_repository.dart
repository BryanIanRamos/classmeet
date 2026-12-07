import '../models/reader.dart';

/// A reviewer's content in the reader modes: Read (87), Visual (88) and
/// Listen (89), plus the user's highlights, its summary (CS10) and its
/// worked example (CS11).
abstract interface class ReaderRepository {
  Future<List<ReaderSection>> fetchSections(String materialId);

  Future<List<Highlight>> fetchHighlights(String materialId);

  Future<Highlight> addHighlight(Highlight highlight);

  Future<MindMap> fetchMindMap(String materialId);

  Future<Transcript> fetchTranscript(String materialId);

  /// The reviewer's summary (CS10); throws for an unknown material.
  Future<ReaderSummary> fetchSummary(String materialId);

  /// The reviewer's worked example (CS11), or null when it has none; throws
  /// for an unknown material.
  Future<WorkedExample?> fetchWorkedExample(String materialId);
}
