import 'package:classmeet/core/code/code_language.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_syntax_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_code_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

Future<void> pump(WidgetTester tester, Widget child, {double width = 380}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

const python = '''
# Average
def average(nums):
    return sum(nums) / len(nums)
''';

/// Every piece of the code text, by its text.
Map<String, TextStyle?> pieces(WidgetTester tester) {
  final text = tester.widget<Text>(find.byKey(const ValueKey('code-text')));
  final map = <String, TextStyle?>{};
  text.textSpan!.visitChildren((span) {
    if (span is TextSpan && span.text != null) map[span.text!] = span.style;
    return true;
  });
  return map;
}

String gutterText(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('code-gutter')),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('label, one number per line, white block with border', (
    tester,
  ) async {
    await pump(
      tester,
      const AppCodeBlock(code: python, language: CodeLanguage.python),
    );
    expect(find.text('Python'), findsOneWidget);
    expect(gutterText(tester), '1\n2\n3');

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AppCodeBlock),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppSyntaxColors.background);
    expect(
      decoration.borderRadius,
      const BorderRadius.all(Radius.circular(AppRadii.sm)),
    );
    expect((decoration.border! as Border).top.color, AppSyntaxColors.border);
  });

  testWidgets('pieces take their syntax colours; keywords are w500', (
    tester,
  ) async {
    await pump(
      tester,
      const AppCodeBlock(code: python, language: CodeLanguage.python),
    );
    final p = pieces(tester);
    expect(p['# Average']!.color, AppSyntaxColors.comment);
    expect(p['def']!.color, AppSyntaxColors.keyword);
    expect(p['def']!.fontWeight, FontWeight.w500);
    expect(p['average']!.color, AppSyntaxColors.function);
    expect(p['return']!.color, AppSyntaxColors.keyword);
  });

  testWidgets('code and line numbers share the size style, so lines match', (
    tester,
  ) async {
    for (final size in AppCodeBlockSize.values) {
      await pump(
        tester,
        AppCodeBlock(code: python, language: CodeLanguage.python, size: size),
      );
      final code = tester.getSize(find.byKey(const ValueKey('code-text')));
      expect(code.height, closeTo(size.lineHeight * 3, 0.01), reason: '$size');
      final gutter = tester.getSize(find.byKey(const ValueKey('code-gutter')));
      expect(gutter.height, closeTo(code.height + size.padding * 2, 0.01));
      final style = tester
          .widget<Text>(find.byKey(const ValueKey('code-text')))
          .style!;
      expect(style.fontFamily, AppTypography.mono);
      expect(style.fontSize, size.style.fontSize);
    }
  });

  testWidgets('without line numbers there is no gutter', (tester) async {
    await pump(
      tester,
      const AppCodeBlock(code: 'Total: 5.0', showLineNumbers: false),
    );
    expect(find.byKey(const ValueKey('code-gutter')), findsNothing);
    expect(find.text('Code'), findsOneWidget, reason: 'plain label');
  });

  testWidgets('a long line scrolls sideways and never overflows at 360', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const long =
        'names = ["Ana", "Ben", "Carla", "Dino", "Ella", "Fe", "Gio", "Hana"]';
    await pump(
      tester,
      const AppCodeBlock(code: long, language: CodeLanguage.python),
      width: 328,
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AppCodeBlock)).width, 328);

    final scroll = find.byKey(const ValueKey('code-scroll-x'));
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(scroll, const Offset(-200, 0));
    await tester.pump();
    expect(position.pixels, greaterThan(0));
  });

  testWidgets('maxHeight caps the code, which then scrolls up and down', (
    tester,
  ) async {
    final code = [for (var i = 0; i < 20; i++) 'x = $i'].join('\n');
    await pump(
      tester,
      AppCodeBlock(
        code: code,
        language: CodeLanguage.python,
        size: AppCodeBlockSize.compact,
        maxHeight: 96,
      ),
    );
    final scroll = find.byKey(const ValueKey('code-scroll-y'));
    expect(tester.getSize(scroll).height, 96);
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
  });

  testWidgets('short code under maxHeight keeps its own height', (
    tester,
  ) async {
    await pump(
      tester,
      const AppCodeBlock(
        code: 'x = 1',
        language: CodeLanguage.python,
        maxHeight: 200,
      ),
    );
    final height = tester.getSize(find.byKey(const ValueKey('code-scroll-y')));
    expect(height.height, lessThan(200));
  });

  testWidgets('a screen reader hears the language, then the code', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      const AppCodeBlock(code: 'print(1)', language: CodeLanguage.python),
    );
    expect(find.bySemanticsLabel(RegExp(r'^Python code')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('print')), findsWidgets);
    handle.dispose();
  });
}
