import 'package:flutter/material.dart';

import '../../../../data/models/note_lists.dart';
import '../../../../data/models/styled_text.dart';
import 'note_styles.dart';

/// A text field controller that keeps bold, italic, colour and size for
/// each character of a reviewer's notes (D-42), and draws them as
/// [NoteStyles] does in the reader.
///
/// Typed text takes the look of the character before it (at the very start,
/// the one after it). The formatting bar changes the selected text; with
/// nothing selected it sets how the next typed text looks, until the cursor
/// moves. [onNotesChanged] hears every change of the text or its looks.
///
/// Lists ([NoteLists]): [toggleList] makes the selected lines bullets or
/// numbers; a line break typed after an item starts the next one (after
/// an empty item it ends the list); numbers are kept counting from 1 as
/// lines come and go.
class RichNotesController extends TextEditingController {
  RichNotesController({
    StyledText notes = const StyledText(),
    this.onNotesChanged,
  }) : _marks = notes.marks,
       super(text: notes.text);

  /// The text or its looks changed.
  ValueChanged<StyledText>? onNotesChanged;

  List<TextMarks> _marks;

  /// How the next typed text looks, set by the bar at a cursor.
  TextMarks? _pending;

  /// The notes as written.
  StyledText get notes => StyledText.fromMarks(text, _marks);

  @override
  set value(TextEditingValue newValue) {
    final old = super.value;
    if (newValue.text != old.text) {
      _marks = _marksAfter(old.text, newValue.text);
      _pending = null;
      super.value = _withLists(old, newValue);
      onNotesChanged?.call(notes);
      return;
    }
    if (newValue.selection != old.selection) _pending = null;
    super.value = newValue;
  }

  /// [next] with its lists kept in order: an item goes on after a typed
  /// line break, and the numbers count again.
  TextEditingValue _withLists(TextEditingValue old, TextEditingValue next) {
    final selection = next.selection;
    final start = selection.isValid ? selection.start : 0;
    final end = selection.isValid ? selection.end : 0;
    final typed = StyledText.fromMarks(next.text, _marks);
    final brokeLine =
        selection.isValid &&
        selection.isCollapsed &&
        start > 0 &&
        next.text.length == old.text.length + 1 &&
        next.text[start - 1] == '\n' &&
        next.text.substring(0, start - 1) + next.text.substring(start) ==
            old.text;
    final edit =
        (brokeLine ? NoteLists.afterBreak(typed, start) : null) ??
        NoteLists.renumber(typed, start, end);
    if (edit.notes.text == next.text) return next;
    _marks = edit.notes.marks;
    return TextEditingValue(
      text: edit.notes.text,
      selection: selection.isValid
          ? TextSelection(baseOffset: edit.start, extentOffset: edit.end)
          : selection,
    );
  }

  /// The marks once [before] became [after]: the characters both keep at
  /// the start and the end keep theirs; what was typed between them looks
  /// like the text it follows (or [_pending]).
  List<TextMarks> _marksAfter(String before, String after) {
    var start = 0;
    final shorter = before.length < after.length ? before.length : after.length;
    while (start < shorter &&
        before.codeUnitAt(start) == after.codeUnitAt(start)) {
      start++;
    }
    var end = 0;
    while (end < shorter - start &&
        before.codeUnitAt(before.length - 1 - end) ==
            after.codeUnitAt(after.length - 1 - end)) {
      end++;
    }
    final typed = after.length - start - end;
    final look =
        _pending ??
        (start > 0
            ? _marks[start - 1]
            : (end > 0 ? _marks[_marks.length - end] : plainMarks));
    return [
      ..._marks.take(start),
      ...List<TextMarks>.filled(typed, look),
      ..._marks.skip(_marks.length - end),
    ];
  }

  TextRange? get _range {
    final s = selection;
    if (!s.isValid || s.isCollapsed) return null;
    return TextRange(start: s.start, end: s.end);
  }

  /// How the selection looks: each mark is on when it is on for all of the
  /// selected text; a colour or size counts when they all share it. At a
  /// cursor, how the next typed text will look.
  TextMarks get currentMarks {
    final range = _range;
    if (range == null) {
      if (_pending case final pending?) return pending;
      final at = selection.isValid ? selection.start : text.length;
      if (at > 0) return _marks[at - 1];
      return _marks.isEmpty ? plainMarks : _marks.first;
    }
    final picked = _marks.sublist(range.start, range.end);
    final first = picked.first;
    return (
      bold: picked.every((m) => m.bold),
      italic: picked.every((m) => m.italic),
      tint: picked.every((m) => m.tint == first.tint)
          ? first.tint
          : TextTint.plain,
      size: picked.every((m) => m.size == first.size)
          ? first.size
          : TextSize.normal,
    );
  }

  /// Gives [change] the marks of the selected text (or of the next typed
  /// text, at a cursor) and keeps what it returns.
  void restyle(TextMarks Function(TextMarks marks) change) {
    final range = _range;
    if (range == null) {
      _pending = change(currentMarks);
      notifyListeners();
      return;
    }
    for (var i = range.start; i < range.end; i++) {
      _marks[i] = change(_marks[i]);
    }
    notifyListeners();
    onNotesChanged?.call(notes);
  }

  /// The kind of list the selected lines are; null when they are not all
  /// one.
  ListKind? get currentList {
    final s = selection;
    final at = s.isValid ? s.start : text.length;
    return NoteLists.kindAt(text, at, s.isValid ? s.end : at);
  }

  /// Makes the selected lines a [kind] list, or plain lines when they are
  /// one already.
  void toggleList(ListKind kind) {
    final s = selection;
    final start = s.isValid ? s.start : text.length;
    final edit = NoteLists.toggle(
      notes,
      start,
      s.isValid ? s.end : start,
      kind,
    );
    _marks = edit.notes.marks;
    _pending = null;
    super.value = TextEditingValue(
      text: edit.notes.text,
      selection: TextSelection(baseOffset: edit.start, extentOffset: edit.end),
    );
    onNotesChanged?.call(notes);
  }

  void toggleBold() {
    final on = !currentMarks.bold;
    restyle((m) => m.copyWith(bold: on));
  }

  void toggleItalic() {
    final on = !currentMarks.italic;
    restyle((m) => m.copyWith(italic: on));
  }

  void setTint(TextTint tint) => restyle((m) => m.copyWith(tint: tint));

  void setSize(TextSize size) => restyle((m) => m.copyWith(size: size));

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final composing = withComposing && value.isComposingRangeValid
        ? value.composing
        : null;
    final edges = <int>{0, text.length};
    for (var i = 1; i < _marks.length; i++) {
      if (_marks[i] != _marks[i - 1]) edges.add(i);
    }
    if (composing != null) {
      edges
        ..add(composing.start)
        ..add(composing.end);
    }
    final cuts = edges.toList()..sort();
    final spans = <TextSpan>[];
    for (var i = 0; i < cuts.length - 1; i++) {
      final a = cuts[i];
      final b = cuts[i + 1];
      if (b <= a) continue;
      var look = NoteStyles.of(_marks[a]);
      if (composing != null && composing.start <= a && b <= composing.end) {
        look = (look ?? const TextStyle()).copyWith(
          decoration: TextDecoration.underline,
        );
      }
      spans.add(TextSpan(text: text.substring(a, b), style: look));
    }
    return TextSpan(style: style, children: spans);
  }
}
