import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/core/widgets/selection/app_toggle_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool value = true,
  ValueChanged<bool>? onChanged,
  double width = 394,
  String title = 'Ask',
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: AppToggleRow(
            title: title,
            caption: 'Try again',
            value: value,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('geometry: 34 tall, the toggle at the end, centred', (
    tester,
  ) async {
    await _pump(tester, onChanged: (_) {});
    final row = tester.getRect(find.byType(AppToggleRow));
    final toggle = tester.getRect(find.byType(AppToggle));
    expect(row.height, 34);
    expect(toggle.size, const Size(44, 24));
    expect(toggle.right, row.right);
    expect(toggle.center.dy, row.center.dy);
    expect(
      tester.getTopLeft(find.text('Try again')).dy -
          tester.getBottomLeft(find.text('Ask')).dy,
      4,
    );
  });

  testWidgets('tapping the toggle reports the new value', (tester) async {
    final values = <bool>[];
    await _pump(tester, onChanged: values.add);
    await tester.tap(find.byType(AppToggle));
    expect(values, [false]);
  });

  testWidgets('disabled ignores taps', (tester) async {
    await _pump(tester);
    await tester.tap(find.byType(AppToggle), warnIfMissed: false);
    expect(tester.takeException(), isNull);
    expect(tester.widget<AppToggle>(find.byType(AppToggle)).onChanged, isNull);
  });

  testWidgets('long text wraps beside the toggle', (tester) async {
    await _pump(
      tester,
      width: 200,
      title: 'A very long title for a setting',
      onChanged: (_) {},
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomRight(find.textContaining('A very')).dx,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(AppToggle)).dx - 16),
    );
  });
}
