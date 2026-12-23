import 'package:classmeet/data/models/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

const TextMarks bold = (
  bold: true,
  italic: false,
  tint: TextTint.plain,
  size: TextSize.normal,
);
const TextMarks red = (
  bold: false,
  italic: false,
  tint: TextTint.red,
  size: TextSize.normal,
);

/// The runs of [text] as (start, end, marks), to compare.
List<(int, int, TextMarks)> runsOf(StyledText text) => [
  for (final r in text.runs) (r.start, r.end, r.marks),
];

void main() {
  test('marks are plain by default and compare by value', () {
    expect(plainMarks.isPlain, isTrue);
    expect(plainMarks.copyWith(bold: true), bold);
    expect(bold.isPlain, isFalse);
    expect(TextTint.values.map((t) => t.label), [
      'Default',
      'Red',
      'Orange',
      'Green',
      'Blue',
      'Teal',
    ]);
    expect(TextSize.values.map((s) => s.label), ['Small', 'Normal', 'Large']);
  });

  test('fromMarks joins alike neighbours and leaves plain text out', () {
    final text = StyledText.fromMarks('abcdef', [
      plainMarks,
      bold,
      bold,
      red,
      plainMarks,
      bold,
    ]);
    expect(runsOf(text), [(1, 3, bold), (3, 4, red), (5, 6, bold)]);
    expect(text.marks, [plainMarks, bold, bold, red, plainMarks, bold]);
    expect(text.marksAt(2), bold);
    expect(text.marksAt(4), plainMarks);
    expect(text.marksAt(99), plainMarks);
  });

  test('slice keeps the marks inside and shifts them', () {
    const text = StyledText('Hello world', [
      StyleRun(start: 0, end: 5, marks: bold),
      StyleRun(start: 6, end: 11, marks: red),
    ]);
    final part = text.slice(3, 8);
    expect(part.text, 'lo wo');
    expect(runsOf(part), [(0, 2, bold), (3, 5, red)]);
    expect(runsOf(text.slice(6)), [(0, 5, red)]);
  });

  test('+ and join keep the marks and merge across the seam', () {
    const a = StyledText('ab', [StyleRun(start: 1, end: 2, marks: bold)]);
    const b = StyledText('cd', [StyleRun(start: 0, end: 1, marks: bold)]);
    expect(runsOf(a + b), [(1, 3, bold)]);
    expect((a + const StyledText()).text, 'ab');
    final joined = StyledText.join([a, b], '\n\n');
    expect(joined.text, 'ab\n\ncd');
    expect(runsOf(joined), [(1, 2, bold), (4, 5, bold)]);
    expect(StyledText.join(const [], '\n\n').isEmpty, isTrue);
  });

  test('restyle changes a range', () {
    const text = StyledText('abcd');
    final styled = text.restyle(1, 3, (m) => m.copyWith(bold: true));
    expect(runsOf(styled), [(1, 3, bold)]);
    final undone = styled.restyle(0, 4, (m) => m.copyWith(bold: false));
    expect(undone.runs, isEmpty);
    expect(identical(text.restyle(2, 2, (m) => bold), text), isTrue);
  });

  test('trim and paragraphs keep the marks with their words', () {
    const text = StyledText('  Key\nboard  \n \n\nMouse.\n\n', [
      StyleRun(start: 2, end: 5, marks: bold),
      StyleRun(start: 17, end: 22, marks: red),
    ]);
    final paragraphs = text.paragraphs;
    expect([for (final p in paragraphs) p.text], ['Key\nboard', 'Mouse.']);
    expect(runsOf(paragraphs[0]), [(0, 3, bold)]);
    expect(runsOf(paragraphs[1]), [(0, 5, red)]);
    expect(const StyledText(' \n ').isBlank, isTrue);
    expect(const StyledText(' \n ').paragraphs, isEmpty);
    expect(const StyledText('  x ').trimLeft().text, 'x ');
    expect(const StyledText('  x ').trimRight().text, '  x');
  });
}
