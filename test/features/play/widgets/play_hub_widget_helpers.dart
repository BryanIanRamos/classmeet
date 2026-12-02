/// Shared helpers for the tests of the Play hub's widgets (frame 122): pump a
/// widget at a width and a text scale, find its box, and read the fill and
/// border of its card.
library;

import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/illustrated_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The width of the design's content column (428 less the page padding) and
/// of the smallest phone's (360 less it).
const designWidth = 394.0;
const narrowWidth = 328.0;

/// The system font size the layouts are also checked at.
const largeText = 1.3;

/// Sets the system text scale for the rest of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Pumps [child] at the top left of the screen, [width] wide, as a page lays
/// out a card.
Future<void> pumpHubWidget(
  WidgetTester tester,
  Widget child, {
  double width = designWidth,
  double textScale = 1,
}) {
  if (textScale != 1) setTextScale(tester, textScale);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

/// [finder]'s box relative to the top left of [of] (the widget under test).
Rect rectIn(WidgetTester tester, Finder of, Finder finder) {
  final origin = tester.getTopLeft(of);
  return tester.getRect(finder).shift(-origin);
}

/// The decoration of the card an [IllustratedCard] draws.
BoxDecoration cardDecoration(WidgetTester tester, [Finder? card]) {
  final box = find.descendant(
    of: card ?? find.byType(IllustratedCard),
    matching: find.byType(DecoratedBox),
  );
  return tester.widget<DecoratedBox>(box.first).decoration as BoxDecoration;
}

/// The colour of the border of a [BoxDecoration] drawn with `Border.all`.
Color? borderColorOf(BoxDecoration decoration) =>
    (decoration.border as Border?)?.top.color;

/// The style of the [Text] showing [text].
TextStyle styleOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;
