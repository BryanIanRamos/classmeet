import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/features/study/presentation/widgets/listen_paragraph.dart';
import 'package:classmeet/features/study/presentation/widgets/listen_paragraphs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<TranscriptSentence> _timed(List<String> texts) => [
  for (var i = 0; i < texts.length; i++)
    TranscriptSentence(
      text: texts[i],
      start: Duration(seconds: i * 10),
      end: Duration(seconds: (i + 1) * 10),
    ),
];

void main() {
  test('a written list is read a line at a time, without bullets (D-42)', () {
    const paragraphs = [
      'Input devices:\n• Keyboard\n• Mouse',
      '1. Fetch\n2. Decode',
    ];
    final transcript = buildTranscript('m', const [
      ReaderSection(
        id: 's',
        materialId: 'm',
        number: '1',
        title: 'Input',
        paragraphs: paragraphs,
      ),
    ]);
    final texts = [for (final s in transcript.sentences) s.text];
    expect(texts, [
      'Input devices:',
      'Keyboard',
      'Mouse',
      '1. Fetch',
      '2. Decode',
    ]);
    expect(groupListenSentences(transcript.sentences, paragraphs), [
      (start: 0, end: 3),
      (start: 3, end: 5),
    ]);
  });

  group('groupListenSentences', () {
    test('as frame 89: one, one, then two sentences', () {
      final sentences = _timed([
        'A computer is a device.',
        'It follows a cycle.',
        'For example, typing.',
        'It displays the result.',
      ]);
      final groups = groupListenSentences(sentences, [
        'A computer is a device.',
        'It follows a cycle.',
        'For example, typing. It displays the result.',
      ]);
      expect(groups, [
        (start: 0, end: 1),
        (start: 1, end: 2),
        (start: 2, end: 4),
      ]);
    });

    test('paragraphs of several sections run on', () {
      final sentences = _timed(['A.', 'B.', 'C.', 'D.', 'E.']);
      final groups = groupListenSentences(sentences, ['A. B.', 'C.', 'D. E.']);
      expect(groups, [
        (start: 0, end: 2),
        (start: 2, end: 3),
        (start: 3, end: 5),
      ]);
    });

    test('white space does not matter', () {
      final sentences = _timed(['A  b.', 'C\nd.']);
      final groups = groupListenSentences(sentences, ['A b.   C d.']);
      expect(groups, [(start: 0, end: 2)]);
    });

    test('text that differs makes every sentence a paragraph', () {
      final sentences = _timed(['One.', 'Two.', 'Three.']);
      for (final paragraphs in [
        ['One. Too.', 'Three.'],
        ['One.', 'Two.'], // a sentence left over
        ['One.', 'Two.', 'Three.', 'Four.'], // too few sentences
        <String>[],
      ]) {
        expect(groupListenSentences(sentences, paragraphs), [
          (start: 0, end: 1),
          (start: 1, end: 2),
          (start: 2, end: 3),
        ], reason: '$paragraphs');
      }
    });

    test('empty paragraphs are skipped; no sentences, no paragraphs', () {
      final sentences = _timed(['A.', 'B.']);
      expect(groupListenSentences(sentences, ['A.', '  ', 'B.']), [
        (start: 0, end: 1),
        (start: 1, end: 2),
      ]);
      expect(groupListenSentences(const [], ['A.']), isEmpty);
      expect(groupListenSentences(const [], const []), isEmpty);
    });
  });

  // The test font draws every character as a 12 wide square; a line is 16
  // high (C1). Each paragraph here is 120 wide: ten characters a line.
  group('ListenParagraph', () {
    Future<void> pump(
      WidgetTester tester,
      List<String> sentences, {
      int? current,
      ValueChanged<int>? onTap,
      GlobalKey? anchor,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: SizedBox(
                  width: 120,
                  child: ListenParagraph(
                    sentences: sentences,
                    current: current,
                    onSentenceTap: onTap ?? (_) {},
                    anchorKey: anchor,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final bands = find.byKey(const ValueKey('listen-band'));

    /// The bands' rectangles, relative to the paragraph's top left.
    List<Rect> bandRects(WidgetTester tester) {
      final origin = tester.getTopLeft(find.byType(Text));
      return [
        for (var i = 0; i < bands.evaluate().length; i++)
          tester.getRect(bands.at(i)).shift(-origin),
      ];
    }

    testWidgets('no current sentence, no band', (tester) async {
      await pump(tester, ['One two.', 'Three.']);
      expect(bands, findsNothing);
      expect(find.text('One two. Three.'), findsOneWidget);
    });

    testWidgets('a band is 20 high, 5 wider than the text on each side', (
      tester,
    ) async {
      await pump(tester, ['Ab cd.'], current: 0);
      // "Ab cd." is 6 characters: 72 wide, 16 high.
      expect(bandRects(tester), [const Rect.fromLTRB(-5, -1, 77, 19)]);
      final box = tester.widget<DecoratedBox>(bands);
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.borderRadius, isNotNull);
      expect((decoration.borderRadius! as BorderRadius).topLeft.x, 20);
    });

    testWidgets('next to a sentence on the same line it stops short', (
      tester,
    ) async {
      await pump(tester, ['Ab.', 'Cd.'], current: 0);
      // "Ab. Cd." on one line: "Ab." is 0 to 36, "Cd." 48 to 84.
      expect(bandRects(tester), [const Rect.fromLTRB(-5, -1, 37, 19)]);
      await pump(tester, ['Ab.', 'Cd.'], current: 1);
      expect(bandRects(tester), [const Rect.fromLTRB(47, -1, 89, 19)]);
    });

    testWidgets('a sentence over two lines has a band on each line', (
      tester,
    ) async {
      // "Ab cd ef gh ij." breaks after "gh" (ten characters a line).
      await pump(tester, ['Xy.', 'Ab cd ef gh ij.'], current: 1);
      final rects = bandRects(tester);
      expect(rects, hasLength(2));
      // The first line: "Ab cd ef" from the 5th character, up to the break.
      expect(rects[0].top, -1);
      expect(rects[0].bottom, 19);
      expect(rects[0].left, 47, reason: 'after "Xy." on the same line');
      expect(rects[1].top, 15);
      expect(rects[1].left, -5, reason: 'a new line starts at the edge');
    });

    testWidgets('tapping a sentence reports its index', (tester) async {
      final taps = <int>[];
      await pump(tester, ['Ab.', 'Cd.', 'Ef gh ij kl.'], onTap: taps.add);
      final origin = tester.getTopLeft(find.byType(Text));
      await tester.tapAt(origin + const Offset(10, 8)); // "Ab."
      await tester.tapAt(origin + const Offset(60, 8)); // "Cd."
      await tester.tapAt(origin + const Offset(100, 8)); // "Ef" on the line
      await tester.tapAt(origin + const Offset(20, 24)); // second line
      expect(taps, [0, 1, 2, 2]);
    });

    testWidgets('the anchor sits over the current sentence', (tester) async {
      final anchor = GlobalKey();
      await pump(
        tester,
        ['Ab.', 'Cd ef gh ij kl.'],
        current: 1,
        anchor: anchor,
      );
      final box = tester.getRect(find.byKey(anchor));
      final all = bandRects(tester);
      final origin = tester.getTopLeft(find.byType(Text));
      final union = all.skip(1).fold(all.first, (a, b) => a.expandToInclude(b));
      expect(box, union.shift(origin));
    });
  });
}
