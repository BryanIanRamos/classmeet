import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/inputs/app_answer_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget field, {
  double width = 370,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: field),
          ),
        ),
      ),
    ),
  );
}

BoxDecoration _box(WidgetTester tester) =>
    tester.widget<DecoratedBox>(find.byKey(AppAnswerField.boxKey)).decoration
        as BoxDecoration;

TextField _textField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

void main() {
  testWidgets('is 46 tall: 1 border + 12 + 20 + 12 + 1 (RQ6)', (tester) async {
    await _pump(tester, const AppAnswerField());
    expect(tester.getSize(find.byType(AppAnswerField)), const Size(370, 46));
    expect(AppAnswerField.height, 46);
    final box = tester.getTopLeft(find.byKey(AppAnswerField.boxKey));
    final text = tester.getTopLeft(find.byType(TextField));
    expect(text - box, const Offset(13, 13));
  });

  testWidgets('Grey-50, a 1 Sage-500 border, radius 16', (tester) async {
    await _pump(tester, const AppAnswerField());
    final d = _box(tester);
    expect(d.color, AppColors.grey50);
    final border = d.border! as Border;
    expect(border.top.color, AppColors.sage500);
    expect(border.top.width, 1);
    expect(d.borderRadius, const BorderRadius.all(Radius.circular(16)));
  });

  testWidgets('the placeholder is "Type your answer…" in B3 Grey-500', (
    tester,
  ) async {
    await _pump(tester, const AppAnswerField());
    expect(find.text('Type your answer…'), findsOneWidget);
    final decoration = _textField(tester).decoration!;
    expect(decoration.hintStyle!.color, AppColors.grey500);
    expect(decoration.hintStyle!.fontSize, AppTypography.b3.fontSize);
    expect(_textField(tester).style!.fontSize, AppTypography.b3.fontSize);
    expect(_textField(tester).style!.color, AppColors.grey900);
  });

  testWidgets('focused, the fill turns Sage-50', (tester) async {
    await _pump(tester, const AppAnswerField());
    await tester.tap(find.byType(AppAnswerField));
    await tester.pump();
    expect(_box(tester).color, AppColors.sage50);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(_box(tester).color, AppColors.grey50);
  });

  testWidgets('reports typing and Done; no suggestions or autocorrect', (
    tester,
  ) async {
    final changes = <String>[];
    final submits = <String>[];
    await _pump(
      tester,
      AppAnswerField(onChanged: changes.add, onSubmitted: submits.add),
    );
    await tester.enterText(find.byType(AppAnswerField), 'RAM');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(changes, ['RAM']);
    expect(submits, ['RAM']);
    final field = _textField(tester);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    expect(field.textInputAction, TextInputAction.done);
  });

  testWidgets('disabled: Grey-200 border, no typing', (tester) async {
    await _pump(tester, const AppAnswerField(enabled: false));
    expect((_box(tester).border! as Border).top.color, AppColors.grey200);
    expect(_textField(tester).enabled, isFalse);
    await tester.tap(find.byType(AppAnswerField));
    await tester.pump();
    expect(_box(tester).color, AppColors.grey50, reason: 'never focused');
  });

  testWidgets('a custom placeholder', (tester) async {
    await _pump(tester, const AppAnswerField(placeholder: 'Your answer'));
    expect(find.text('Your answer'), findsOneWidget);
  });

  testWidgets('no overflow at 296 wide with text x1.3', (tester) async {
    await _pump(tester, const AppAnswerField(), width: 296, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}
