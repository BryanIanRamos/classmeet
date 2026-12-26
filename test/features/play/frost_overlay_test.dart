import 'package:classmeet/features/play/presentation/widgets/frost_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ice over the 1v1 screen while a Freeze holds the user's answer.

Future<void> _pump(
  WidgetTester tester, {
  required bool frozen,
  bool reduceMotion = false,
  VoidCallback? onTap,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Stack(
        children: [
          Center(
            child: TextButton(onPressed: onTap, child: const Text('Answer')),
          ),
          Positioned.fill(child: FrostOverlay(frozen: frozen)),
        ],
      ),
    ),
  ),
);

FrostPainter? _painter(WidgetTester tester) {
  final paints = tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byType(FrostOverlay),
      matching: find.byType(CustomPaint),
    ),
  );
  return paints.map((p) => p.painter).whereType<FrostPainter>().firstOrNull;
}

void main() {
  testWidgets('no ice while the answer is free', (tester) async {
    await _pump(tester, frozen: false);
    expect(_painter(tester), isNull);
  });

  testWidgets('frost creeps in, the flakes fall, then it melts', (
    tester,
  ) async {
    await _pump(tester, frozen: false);
    await _pump(tester, frozen: true);
    await tester.pump(FrostOverlay.creepTime * 0.5);
    final creeping = _painter(tester)!.amount;
    expect(creeping, inExclusiveRange(0, 1));
    await tester.pump(FrostOverlay.creepTime);
    expect(_painter(tester)!.amount, 1);

    final fall = _painter(tester)!.fall;
    await tester.pump(FrostOverlay.fallTime * 0.25);
    expect(_painter(tester)!.fall, isNot(fall), reason: 'the flakes move');

    await _pump(tester, frozen: false);
    await tester.pump(FrostOverlay.meltTime * 0.5);
    expect(_painter(tester)!.amount, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_painter(tester), isNull);
  });

  testWidgets('it never takes a tap', (tester) async {
    var taps = 0;
    await _pump(tester, frozen: true, onTap: () => taps++);
    await tester.pump(FrostOverlay.creepTime);
    await tester.tap(find.text('Answer'));
    expect(taps, 1);
    await _pump(tester, frozen: false);
    await tester.pumpAndSettle();
  });

  testWidgets('with reduced motion it comes and goes at once', (tester) async {
    await _pump(tester, frozen: true, reduceMotion: true);
    expect(_painter(tester)!.amount, 1);
    final fall = _painter(tester)!.fall;
    await tester.pump(FrostOverlay.fallTime * 0.25);
    expect(_painter(tester)!.fall, fall, reason: 'the flakes stand still');
    await _pump(tester, frozen: false, reduceMotion: true);
    expect(_painter(tester), isNull);
  });
}
