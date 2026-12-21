import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:classmeet/features/study/presentation/widgets/note_format_bar.dart';
import 'package:classmeet/features/study/presentation/widgets/rich_notes_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<(int, int, TextMarks)> runsOf(StyledText text) => [
  for (final r in text.runs) (r.start, r.end, r.marks),
];

final TextMarks bold = plainMarks.copyWith(bold: true);

void main() {
  group('RichNotesController (D-42)', () {
    test('starts from styled notes and reports changes', () {
      final heard = <StyledText>[];
      final c = RichNotesController(
        notes: StyledText('Hi you', [StyleRun(start: 0, end: 2, marks: bold)]),
        onNotesChanged: heard.add,
      );
      expect(c.text, 'Hi you');
      expect(runsOf(c.notes), [(0, 2, bold)]);
      c.selection = const TextSelection(baseOffset: 3, extentOffset: 6);
      expect(heard, isEmpty, reason: 'a selection is no change');
      c.toggleItalic();
      expect(heard.last.runs.last.marks.italic, isTrue);
    });

    test('typed text looks like the text before it', () {
      final c = RichNotesController(
        notes: StyledText('ab', [StyleRun(start: 0, end: 1, marks: bold)]),
      );
      c.value = const TextEditingValue(
        text: 'aXb',
        selection: TextSelection.collapsed(offset: 2),
      );
      expect(runsOf(c.notes), [(0, 2, bold)]);
      // At the very start it takes the look of what follows.
      c.value = const TextEditingValue(
        text: 'YaXb',
        selection: TextSelection.collapsed(offset: 1),
      );
      expect(runsOf(c.notes), [(0, 3, bold)]);
      // Deleting keeps the rest.
      c.value = const TextEditingValue(
        text: 'Yb',
        selection: TextSelection.collapsed(offset: 1),
      );
      expect(runsOf(c.notes), [(0, 1, bold)]);
    });

    test('at a cursor the bar sets the look of the next typed text', () {
      final c = RichNotesController(notes: const StyledText('ab'))
        ..selection = const TextSelection.collapsed(offset: 2);
      c.toggleBold();
      expect(c.currentMarks.bold, isTrue);
      expect(c.notes.runs, isEmpty, reason: 'nothing typed yet');
      c.value = const TextEditingValue(
        text: 'abc',
        selection: TextSelection.collapsed(offset: 3),
      );
      expect(runsOf(c.notes), [(2, 3, bold)]);
      // Moving the cursor drops a look set but not used.
      c
        ..selection = const TextSelection.collapsed(offset: 1)
        ..setTint(TextTint.red)
        ..selection = const TextSelection.collapsed(offset: 0);
      expect(c.currentMarks.tint, TextTint.plain);
    });

    test('the bar restyles the selection; a mixed one reads as off', () {
      final c = RichNotesController(
        notes: StyledText('abcd', [StyleRun(start: 0, end: 2, marks: bold)]),
      )..selection = const TextSelection(baseOffset: 0, extentOffset: 4);
      expect(c.currentMarks.bold, isFalse);
      c.toggleBold();
      expect(runsOf(c.notes), [(0, 4, bold)]);
      c.toggleBold();
      expect(c.notes.runs, isEmpty);
      c
        ..setSize(TextSize.large)
        ..setTint(TextTint.green);
      expect(c.currentMarks.size, TextSize.large);
      expect(c.currentMarks.tint, TextTint.green);
    });

    testWidgets('draws its looks in the field', (tester) async {
      final c = RichNotesController(
        notes: StyledText('ab', [
          StyleRun(start: 1, end: 2, marks: plainMarks.copyWith(bold: true)),
        ]),
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(child: TextField(controller: c)),
        ),
      );
      final span = c.buildTextSpan(
        context: tester.element(find.byType(TextField)),
        withComposing: false,
      );
      final children = span.children!.cast<TextSpan>();
      expect([for (final s in children) s.text], ['a', 'b']);
      expect(children[1].style!.fontWeight, FontWeight.w700);
    });
  });

  group('NoteFormatBar', () {
    late RichNotesController controller;

    Future<void> pump(WidgetTester tester) async {
      controller = RichNotesController(notes: const StyledText('Hello'))
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 5);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: NoteFormatBar(controller: controller),
            ),
          ),
        ),
      );
    }

    testWidgets('bold and italic toggle the selection', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(NoteFormatBar.boldKey));
      await tester.tap(find.byKey(NoteFormatBar.italicKey));
      await tester.pump();
      final marks = controller.notes.runs.single.marks;
      expect((marks.bold, marks.italic), (true, true));
      expect(find.bySemanticsLabel(NoteFormatBar.boldLabel), findsOneWidget);
    });

    testWidgets('Colour opens the swatches; a pick closes them', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(NoteFormatBar.tintKeyOf(TextTint.red)), findsNothing);
      await tester.tap(find.byKey(NoteFormatBar.colourKey));
      await tester.pump();
      for (final tint in TextTint.values) {
        expect(find.byKey(NoteFormatBar.tintKeyOf(tint)), findsOneWidget);
      }
      final red = tester.widget<Container>(
        find.descendant(
          of: find.byKey(NoteFormatBar.tintKeyOf(TextTint.red)),
          matching: find.byType(Container),
        ),
      );
      expect((red.decoration! as BoxDecoration).color, AppColors.ember700);
      await tester.tap(find.byKey(NoteFormatBar.tintKeyOf(TextTint.red)));
      await tester.pump();
      expect(controller.notes.runs.single.marks.tint, TextTint.red);
      expect(find.byKey(NoteFormatBar.tintKeyOf(TextTint.red)), findsNothing);
    });

    testWidgets('Size offers Small, Normal and Large', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(NoteFormatBar.sizeKey));
      await tester.pump();
      expect(find.text('Small'), findsOneWidget);
      expect(find.text('Normal'), findsOneWidget);
      await tester.tap(find.text('Large'));
      await tester.pump();
      expect(controller.notes.runs.single.marks.size, TextSize.large);
      expect(find.text('Large'), findsNothing);
    });

    testWidgets('no overflow at 360', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester);
      await tester.tap(find.byKey(NoteFormatBar.colourKey));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
