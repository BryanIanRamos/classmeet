import '../../../../data/models/note_lists.dart';
import '../../../../data/models/reader.dart';

/// A paragraph of the transcript: the sentences from [start] up to, but not
/// including, [end] (indices into the transcript's sentences).
typedef ListenParagraphRange = ({int start, int end});

/// Groups the transcript's [sentences] into paragraphs, as frame 89 shows
/// them (the sentences of a paragraph run on, a blank line between
/// paragraphs).
///
/// A transcript only has sentences; the paragraphs come from the reviewer's
/// text ([paragraphs], section after section). A paragraph takes as many of
/// the next sentences as make up its text (compared with the white space
/// squeezed). When the sentences do not line up with the text, or some are
/// left over, every sentence is a paragraph of its own.
List<ListenParagraphRange> groupListenSentences(
  List<TranscriptSentence> sentences,
  Iterable<String> paragraphs,
) {
  final groups = <ListenParagraphRange>[];
  var next = 0;
  for (final paragraph in paragraphs) {
    final target = _squeeze(NoteLists.spoken(paragraph));
    if (target.isEmpty) continue;
    final start = next;
    var joined = '';
    while (next < sentences.length && joined.length < target.length) {
      final sentence = _squeeze(sentences[next].text);
      joined = joined.isEmpty ? sentence : '$joined $sentence';
      next++;
    }
    if (joined != target) return _eachOnItsOwn(sentences);
    groups.add((start: start, end: next));
  }
  if (next < sentences.length) return _eachOnItsOwn(sentences);
  return groups;
}

List<ListenParagraphRange> _eachOnItsOwn(List<TranscriptSentence> sentences) =>
    [for (var i = 0; i < sentences.length; i++) (start: i, end: i + 1)];

String _squeeze(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();
