import 'package:classmeet/data/models/note_lists.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

final TextMarks bold = plainMarks.copyWith(bold: true);

/// The edit as (text, start, end), to compare.
(String, int, int) of(ListEdit? edit) =>
    (edit!.notes.text, edit.start, edit.end);

void main() {
  test('items: bullets and numbers, with their markers', () {
    expect(NoteLists.itemOf('• Keyboard'), (
      kind: ListKind.bullet,
      marker: '•',
      prefixLength: 2,
    ));
    expect(NoteLists.itemOf('12. Store'), (
      kind: ListKind.numbered,
      marker: '12.',
      prefixLength: 4,
    ));
    expect(NoteLists.itemOf('Keyboard'), isNull);
    expect(NoteLists.itemOf('1.5 GHz'), isNull);
    expect(NoteLists.itemOf('•Keyboard'), isNull);
  });

  test('linesOf splits at line breaks', () {
    expect(NoteLists.linesOf('ab\n\ncd'), [
      (start: 0, end: 2),
      (start: 3, end: 3),
      (start: 4, end: 6),
    ]);
  });

  group('toggle', () {
    test('a cursor makes its line an item; again makes it plain', () {
      const notes = StyledText('Input:\nKeyboard');
      final on = NoteLists.toggle(notes, 10, 10, ListKind.bullet);
      expect(of(on), ('Input:\n• Keyboard', 12, 12));
      final off = NoteLists.toggle(on.notes, on.start, on.end, ListKind.bullet);
      expect(of(off), ('Input:\nKeyboard', 10, 10));
    });

    test('an empty line gets the prefix and the cursor after it', () {
      final edit = NoteLists.toggle(
        const StyledText(),
        0,
        0,
        ListKind.numbered,
      );
      expect(of(edit), ('1. ', 3, 3));
    });

    test('a selection numbers each filled line and skips blank ones', () {
      const notes = StyledText('Fetch\nDecode\n\nExecute');
      final edit = NoteLists.toggle(notes, 0, 21, ListKind.numbered);
      expect(edit.notes.text, '1. Fetch\n2. Decode\n\n1. Execute');
      expect((edit.start, edit.end), (3, 30));
      expect(NoteLists.kindAt(edit.notes.text, 0, 30), ListKind.numbered);
    });

    test('a line of the other kind changes kind', () {
      const notes = StyledText('• A\n1. B');
      final edit = NoteLists.toggle(notes, 0, 8, ListKind.numbered);
      expect(edit.notes.text, '1. A\n2. B');
      expect(NoteLists.kindAt('• A\n1. B', 0, 8), isNull);
    });

    test('a selection ending at a line start leaves that line', () {
      const notes = StyledText('A\nB');
      final edit = NoteLists.toggle(notes, 0, 2, ListKind.bullet);
      expect(edit.notes.text, '• A\nB');
    });

    test('marks stay with their words', () {
      final notes = StyledText('RAM', [
        StyleRun(start: 0, end: 3, marks: bold),
      ]);
      final edit = NoteLists.toggle(notes, 0, 0, ListKind.bullet);
      expect(edit.notes.text, '• RAM');
      final run = edit.notes.runs.single;
      expect((run.start, run.end), (2, 5));
    });
  });

  group('afterBreak', () {
    test('an item goes on in the new line', () {
      const bullets = StyledText('• Keyboard\n');
      expect(of(NoteLists.afterBreak(bullets, 11)), ('• Keyboard\n• ', 13, 13));
      const numbers = StyledText('1. Fetch\n');
      expect(of(NoteLists.afterBreak(numbers, 9)), ('1. Fetch\n2. ', 12, 12));
    });

    test('a break inside an item splits it into two items', () {
      const notes = StyledText('• Key\nboard');
      expect(of(NoteLists.afterBreak(notes, 6)), ('• Key\n• board', 8, 8));
    });

    test('a break after an empty item ends the list', () {
      const notes = StyledText('• Keyboard\n• \n');
      expect(of(NoteLists.afterBreak(notes, 14)), ('• Keyboard\n', 11, 11));
    });

    test('nothing to do after a plain line', () {
      expect(NoteLists.afterBreak(const StyledText('Input\n'), 6), isNull);
      expect(NoteLists.afterBreak(const StyledText('Input'), 3), isNull);
    });
  });

  test('renumber counts each run from 1 and keeps the cursor', () {
    const notes = StyledText('1. A\n3. B\n9. C\nNote\n5. D');
    final edit = NoteLists.renumber(notes, 13, 13);
    expect(edit.notes.text, '1. A\n2. B\n3. C\nNote\n1. D');
    expect((edit.start, edit.end), (13, 13));
    final ten = NoteLists.renumber(
      StyledText(List.generate(10, (i) => '1. x').join('\n')),
      0,
      0,
    );
    expect(ten.notes.text.split('\n').last, '10. x');
  });

  test('spoken drops the bullets, not the numbers', () {
    expect(
      NoteLists.spoken('Input:\n• Keyboard\n• Mouse'),
      'Input:\nKeyboard\nMouse',
    );
    expect(NoteLists.spoken('1. Fetch'), '1. Fetch');
  });

  test('StyledText.replace keeps the marks around it', () {
    final text = StyledText('abcd', [StyleRun(start: 0, end: 4, marks: bold)]);
    final replaced = text.replace(1, 3, 'XYZ');
    expect(replaced.text, 'aXYZd');
    expect([for (final r in replaced.runs) (r.start, r.end)], [(0, 1), (4, 5)]);
  });
}
