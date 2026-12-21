import 'styled_text.dart';

/// A list in written notes (D-42): bullets or numbers.
enum ListKind { bullet, numbered }

/// Notes after a list edit, with the selection moved along ([start] to
/// [end]; equal for a cursor).
typedef ListEdit = ({StyledText notes, int start, int end});

/// A list item's line: its [kind], the [marker] the reader draws ("•",
/// "2.") and the length of its prefix in the text ("• ", "2. ").
typedef ListItem = ({ListKind kind, String marker, int prefixLength});

/// Bullet and numbered lists in written notes (D-42).
///
/// A list item is a line that starts with "• " or with a number, a dot and
/// a space ("1. "). The prefixes are part of the text, so lists need
/// nothing of their own when they are saved, read or explained. Numbers
/// count from 1 down each run of numbered lines; any other line, a blank
/// one included, starts the count again.
abstract final class NoteLists {
  static const bulletPrefix = '• ';
  static final _numbered = RegExp(r'^(\d{1,3})\. ');
  static final _bulletLine = RegExp(r'^• ', multiLine: true);

  /// The list item [line] starts, or null.
  static ListItem? itemOf(String line) {
    if (line.startsWith(bulletPrefix)) {
      return (
        kind: ListKind.bullet,
        marker: '•',
        prefixLength: bulletPrefix.length,
      );
    }
    final number = _numbered.firstMatch(line);
    if (number == null) return null;
    return (
      kind: ListKind.numbered,
      marker: '${number[1]}.',
      prefixLength: number.end,
    );
  }

  /// Where each line of [text] starts and ends (without its line break).
  static List<({int start, int end})> linesOf(String text) {
    final lines = <({int start, int end})>[];
    var start = 0;
    while (true) {
      final end = text.indexOf('\n', start);
      if (end < 0) {
        lines.add((start: start, end: text.length));
        return lines;
      }
      lines.add((start: start, end: end));
      start = end + 1;
    }
  }

  /// The lines a selection from [start] to [end] is on. A selection that
  /// ends where a line starts leaves that line out.
  static List<({int start, int end})> _touched(
    String text,
    int start,
    int end,
  ) => [
    for (final line in linesOf(text))
      if (line.end >= start &&
          line.start <= end &&
          !(end > start && line.start == end))
        line,
  ];

  /// The kind of list the selection's lines are, when they all are one
  /// (blank lines aside); null otherwise.
  static ListKind? kindAt(String text, int start, int end) {
    final lines = _filled(text, _touched(text, start, end));
    ListKind? kind;
    for (final line in lines) {
      final item = itemOf(text.substring(line.start, line.end));
      if (item == null || (kind != null && item.kind != kind)) return null;
      kind = item.kind;
    }
    return kind;
  }

  /// The lines with text; all of them when none has any.
  static List<({int start, int end})> _filled(
    String text,
    List<({int start, int end})> lines,
  ) {
    final filled = [
      for (final l in lines)
        if (text.substring(l.start, l.end).trim().isNotEmpty) l,
    ];
    return filled.isEmpty ? lines : filled;
  }

  /// Makes the selection's lines a [kind] list, or plain lines when they
  /// all are one already. A line of the other kind changes kind.
  static ListEdit toggle(StyledText notes, int start, int end, ListKind kind) {
    final lines = _filled(notes.text, _touched(notes.text, start, end));
    final off = kindAt(notes.text, start, end) == kind;
    final prefix = off ? '' : (kind == ListKind.bullet ? bulletPrefix : '1. ');
    var edit = (notes: notes, start: start, end: end);
    for (final line in lines.reversed) {
      final text = edit.notes.text.substring(line.start, line.end);
      final old = itemOf(text)?.prefixLength ?? 0;
      edit = _replace(edit, line.start, line.start + old, prefix);
    }
    return renumber(edit.notes, edit.start, edit.end);
  }

  /// After a line break was typed just before [cursor]: a list item goes on
  /// in the new line; a break after an empty item ends the list instead
  /// (the empty item and the break are taken away). Null when the line
  /// before the break is no list item.
  static ListEdit? afterBreak(StyledText notes, int cursor) {
    final text = notes.text;
    if (cursor <= 0 || cursor > text.length || text[cursor - 1] != '\n') {
      return null;
    }
    final lineStart = text.lastIndexOf('\n', cursor - 2) + 1;
    final line = text.substring(lineStart, cursor - 1);
    final item = itemOf(line);
    if (item == null) return null;
    final edit = (notes: notes, start: cursor, end: cursor);
    if (line.substring(item.prefixLength).trim().isEmpty) {
      final ended = _replace(edit, lineStart, cursor, '');
      return renumber(ended.notes, lineStart, lineStart);
    }
    final next = item.kind == ListKind.bullet ? bulletPrefix : '1. ';
    final added = _replace(edit, cursor, cursor, next);
    return renumber(added.notes, added.start, added.end);
  }

  /// Numbers each run of numbered lines from 1.
  static ListEdit renumber(StyledText notes, int start, int end) {
    final text = notes.text;
    final fixes = <(int, int, String)>[];
    var count = 0;
    for (final line in linesOf(text)) {
      final number = _numbered.firstMatch(text.substring(line.start, line.end));
      if (number == null) {
        count = 0;
        continue;
      }
      count++;
      if (number[1] != '$count') {
        fixes.add((line.start, line.start + number[1]!.length, '$count'));
      }
    }
    var edit = (notes: notes, start: start, end: end);
    for (final (from, to, digits) in fixes.reversed) {
      edit = _replace(edit, from, to, digits, keepStart: true);
    }
    return edit;
  }

  /// [paragraph] as it is read aloud: without its bullets.
  static String spoken(String paragraph) =>
      paragraph.replaceAll(_bulletLine, '');

  /// [edit] with the text from [from] up to [to] replaced by [text]. A
  /// cursor inside moves after the new text; one at [from] stays when
  /// [keepStart] (a renumbered line keeps a cursor at its start).
  static ListEdit _replace(
    ListEdit edit,
    int from,
    int to,
    String text, {
    bool keepStart = false,
  }) {
    int moved(int p) {
      if (p < from || (keepStart && p == from)) return p;
      if (p > to) return p - (to - from) + text.length;
      return from + text.length;
    }

    return (
      notes: edit.notes.replace(from, to, text),
      start: moved(edit.start),
      end: moved(edit.end),
    );
  }
}
