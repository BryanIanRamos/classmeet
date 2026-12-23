import '../models/reader.dart';

/// A reviewer's content in the reader modes: Read (87), Visual (88) and
/// Listen (89), plus the user's highlights, its summary (CS10), its worked
/// example (CS11) and its visual summary (CP7).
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

  /// The reviewer's visual summary (CP7): its main ideas, connected; throws
  /// for an unknown material.
  Future<VisualSummary> fetchVisualSummary(String materialId);

  /// The explanations kept from "Explain simply" in [materialId], newest
  /// first (GAP-30).
  Future<List<SavedNote>> fetchNotes(String materialId);

  /// Keeps [note] and returns it with its id. The same explanation of the
  /// same sentence is kept once.
  Future<SavedNote> saveNote(SavedNote note);

  Future<void> deleteNote(String noteId);
}
