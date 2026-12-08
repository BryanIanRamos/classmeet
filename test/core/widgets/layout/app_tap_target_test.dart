import 'package:classmeet/core/widgets/layout/app_tap_target.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 20 × 20 control at (100, 100), tapped through an [AppTapTarget].
Future<List<String>> _pump(
  WidgetTester tester, {
  Size size = const Size(20, 20),
}) async {
  final taps = <String>[];
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Positioned(
            left: 100,
            top: 100,
            child: AppTapTarget(
              child: Semantics(
                button: true,
                child: GestureDetector(
                  key: const ValueKey('control'),
                  onTap: () => taps.add('tap'),
                  child: SizedBox.fromSize(size: size, child: const Text('Go')),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  return taps;
}

void main() {
  testWidgets('keeps the layout and grows the node to 48 × 48, labelled', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getRect(find.byType(AppTapTarget)),
      const Rect.fromLTWH(100, 100, 20, 20),
    );
    final node = tester.getSemantics(find.byType(AppTapTarget));
    expect(node.rect, const Rect.fromLTRB(-14, -14, 34, 34));
    expect(node.label, 'Go');
    expect(node.flagsCollection.isButton, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a tap in the margin reaches the control; beyond it, nothing', (
    tester,
  ) async {
    final taps = await _pump(tester);
    // 10 above and 10 left of the control: inside the 14 margin.
    await tester.tapAt(const Offset(90, 90));
    await tester.tapAt(const Offset(130, 130));
    expect(taps, ['tap', 'tap']);
    await tester.tapAt(const Offset(80, 110));
    await tester.tapAt(const Offset(110, 140));
    expect(taps, hasLength(2));
  });

  testWidgets('a control of 48 or more keeps its own size', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, size: const Size(120, 56));
    final node = tester.getSemantics(find.byType(AppTapTarget));
    expect(node.rect, const Rect.fromLTWH(0, 0, 120, 56));
    semantics.dispose();
  });
}
