import 'package:classmeet/features/play/presentation/screens/summit_climb_preview_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_mountain.dart';
import 'package:classmeet/features/profile/presentation/widgets/owl_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPreview(WidgetTester tester, {double width = 428}) async {
    tester.view
      ..physicalSize = Size(width, 870)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const MaterialApp(home: SummitClimbPreviewScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  OwlView owlOf(WidgetTester tester, String name) => tester.widget<OwlView>(
    find.descendant(
      of: find
          .ancestor(of: find.text(name).first, matching: find.byType(Stack))
          .first,
      matching: find.byType(OwlView),
    ),
  );

  /// Plays [ms] of frames; the mountain moves at most 50 ms a frame.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
  }

  testWidgets('the world is taller than the view and the view scrolls', (
    tester,
  ) async {
    await pumpPreview(tester);
    final view = tester.getSize(find.byType(SummitMountain));
    expect(
      SummitMountain.worldHeight(SummitMountain.defaultLegs),
      greaterThan(view.height * 2),
    );
    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    // The camera starts on the team at Base, at the bottom of the world.
    expect(
      scroll.controller!.offset,
      scroll.controller!.position.maxScrollExtent,
    );
    expect(find.text('Base'), findsOneWidget);
    expect(find.text('You'), findsWidgets);
  });

  testWidgets('a right answer climbs in the climbing pose, then stops', (
    tester,
  ) async {
    await pumpPreview(tester);
    await tapButton(tester, 'Right answer');
    await run(tester, 200);
    expect(owlOf(tester, 'Mika').climbing, isTrue);
    expect(owlOf(tester, 'Mika').expression, OwlExpression.focused);
    await run(tester, 3000);
    await run(tester, 50);
    expect(owlOf(tester, 'Mika').climbing, isFalse);
  });

  testWidgets('a slip hangs and scares Jun and worries the others; a pull '
      'brings him back', (tester) async {
    await pumpPreview(tester);
    await tapButton(tester, 'Jun slips');
    await run(tester, 600);
    expect(owlOf(tester, 'Jun').hanging, isTrue);
    expect(owlOf(tester, 'Jun').expression, OwlExpression.scared);
    expect(owlOf(tester, 'Mika').expression, OwlExpression.worried);
    expect(find.byType(Transform), findsWidgets);

    await tapButton(tester, 'Pull Jun up');
    await run(tester, 1000);
    await run(tester, 50);
    expect(owlOf(tester, 'Jun').hanging, isFalse);
    expect(owlOf(tester, 'Jun').expression, OwlExpression.happy);
    await run(tester, 2000);
    expect(owlOf(tester, 'Jun').expression, OwlExpression.focused);
  });

  testWidgets('with reduced motion a slip hangs at once', (tester) async {
    tester.view
      ..physicalSize = const Size(428, 870)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: SummitClimbPreviewScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tapButton(tester, 'Jun slips');
    await run(tester, 16);
    expect(owlOf(tester, 'Jun').hanging, isTrue);
    expect(owlOf(tester, 'Jun').animate, isFalse);
  });

  testWidgets('the summit cheers and fits at 360', (tester) async {
    await pumpPreview(tester, width: 360);
    await tapButton(tester, 'Summit');
    await run(tester, 14000);
    expect(owlOf(tester, 'Jun').victory, isTrue);
    expect(owlOf(tester, 'Jun').expression, OwlExpression.happy);
    expect(tester.takeException(), isNull);
    // The art is absent in tests: the owls fall back to plain shapes.
    expect(find.byType(BossFightActor), findsNothing);
  });
}
