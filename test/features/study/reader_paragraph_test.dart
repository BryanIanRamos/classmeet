import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:classmeet/features/study/presentation/widgets/note_styles.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_paragraph.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The leaf spans of the paragraph's text, by their text.
Map<String, TextSpan> spansIn(WidgetTester tester) {
  final spans = <String, TextSpan>{};
  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    text.text.visitChildren((span) {
      if (span is TextSpan && span.text != null) spans[span.text!] = span;
      return true;
    });
  }
  return spans;
}

const TextMarks boldRed = (
  bold: true,
  italic: false,
  tint: TextTint.red,
  size: TextSize.normal,
);
const TextMarks largeItalic = (
  bold: false,
  italic: true,
  tint: TextTint.plain,
  size: TextSize.large,
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<TextRange> highlights = const [],
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ReaderParagraph(
          // In a section whose first paragraph ("Intro.") came before it.
          text: 'The CPU runs code. RAM holds it.',
          offset: 8,
          highlights: highlights,
          styles: const [
            StyleRun(start: 12, end: 15, marks: boldRed),
            StyleRun(start: 27, end: 40, marks: largeItalic),
          ],
          onSentenceTap: (_) {},
        ),
      ),
    ),
  );

  testWidgets('draws bold, italic, colour and size (D-42)', (tester) async {
    await pump(tester);
    final spans = spansIn(tester);
    final cpu = spans['CPU']!.style!;
    expect(cpu.fontWeight, FontWeight.w700);
    expect(cpu.color, AppColors.ember700);
    final ram = spans['RAM holds it.']!.style!;
    expect(ram.fontStyle, FontStyle.italic);
    expect(ram.fontSize, AppTypography.s1.fontSize);
    expect(spans['The '], isNotNull);
    expect(spans['The ']!.style, isNull);
  });

  testWidgets('a highlight keeps the styles under it', (tester) async {
    await pump(tester, highlights: const [TextRange(start: 8, end: 26)]);
    final cpu = spansIn(tester)['CPU']!.style!;
    expect(cpu.backgroundColor, AppColors.plume50);
    expect(cpu.color, AppColors.ember700);
  });

  test('NoteStyles maps every mark', () {
    expect(NoteStyles.of(plainMarks), isNull);
    expect(NoteStyles.colorOf(TextTint.plain), isNull);
    for (final tint in TextTint.values.skip(1)) {
      expect(NoteStyles.colorOf(tint), isNotNull, reason: tint.name);
    }
    final small = NoteStyles.of(plainMarks.copyWith(size: TextSize.small))!;
    expect(small.fontSize, AppTypography.c1.fontSize);
    expect(small.height, AppTypography.c1.height);
  });
}
