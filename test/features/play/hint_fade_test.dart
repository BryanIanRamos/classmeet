import 'package:classmeet/features/play/presentation/widgets/hint_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// An answer option a Hint takes away fades, then folds shut.

const _option = Key('option');

Future<void> _pump(
  WidgetTester tester, {
  required bool gone,
  bool reduceMotion = false,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: Column(
          children: [
            HintFade(
              gone: gone,
              child: const SizedBox(key: _option, height: 56),
            ),
            const SizedBox(key: Key('below'), height: 56),
          ],
        ),
      ),
    ),
  ),
);

double _opacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: find.byKey(_option), matching: find.byType(Opacity)),
    )
    .opacity;

double _belowTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const Key('below'))).dy;

void main() {
  testWidgets('a shown option stays as it is', (tester) async {
    await _pump(tester, gone: false);
    expect(find.byKey(_option), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('a taken option fades, then folds shut', (tester) async {
    await _pump(tester, gone: false);
    final top = _belowTop(tester);
    await _pump(tester, gone: true);

    // Fading: still there, see-through, and not tappable.
    await tester.pump(HintFade.time * 0.3);
    expect(find.byKey(_option), findsOneWidget);
    expect(_opacity(tester), inExclusiveRange(0, 1));
    expect(
      find.ancestor(
        of: find.byKey(_option),
        matching: find.byWidgetPredicate(
          (w) => w is IgnorePointer && w.ignoring,
        ),
      ),
      findsWidgets,
    );
    expect(_belowTop(tester), top);

    // Folding: what is below moves up.
    await tester.pump(HintFade.time * 0.5);
    expect(_belowTop(tester), lessThan(top));

    await tester.pumpAndSettle();
    expect(find.byKey(_option), findsNothing);
    expect(_belowTop(tester), top - 56);
  });

  testWidgets('with reduced motion it goes at once', (tester) async {
    await _pump(tester, gone: false, reduceMotion: true);
    await _pump(tester, gone: true, reduceMotion: true);
    await tester.pump();
    expect(find.byKey(_option), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('one gone from the start never shows', (tester) async {
    await _pump(tester, gone: true);
    expect(find.byKey(_option), findsNothing);
  });

  testWidgets('a new question brings it back', (tester) async {
    await _pump(tester, gone: true);
    await _pump(tester, gone: false);
    expect(find.byKey(_option), findsOneWidget);
  });
}
