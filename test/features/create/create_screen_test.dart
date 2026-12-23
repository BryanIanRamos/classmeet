import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/create_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/presentation/screens/create_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/create_talon_pill.dart';
import 'package:classmeet/features/create/presentation/widgets/create_tool_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_test_helpers.dart';

final _pill = find.byKey(const ValueKey('create-talon-pill'));

Finder _draftCard(Draft draft) =>
    find.byKey(ValueKey('create-draft-${draft.id}'));

/// A label of the screen's own bottom nav.
Finder _navLabel(String label) =>
    find.descendant(of: find.byType(AppBottomNav), matching: find.text(label));

void main() {
  group('CreateScreen (121): what it shows', () {
    testWidgets('the header, the credits note, the tools and the drafts', (
      tester,
    ) async {
      await pumpCreateScreen(tester);

      expect(find.text(CreateScreen.title), findsOneWidget);
      expect(find.text(CreateScreen.subtitle), findsOneWidget);
      expect(find.text('Your talon credits'), findsOneWidget);
      expect(
        find.descendant(
          of: _pill,
          matching: find.text(CreateTalonPill.labelFor(24)),
        ),
        findsOneWidget,
      );
      for (final tool in CreateTool.values) {
        expect(
          find.descendant(of: toolRow(tool), matching: find.text(tool.label)),
          findsOneWidget,
          reason: tool.name,
        );
      }
      expect(find.text(CreateScreen.continueTitle), findsOneWidget);
      expect(find.text('1 draft'), findsOneWidget);
      expect(
        find.descendant(
          of: _draftCard(sampleDrafts.first),
          matching: find.text(sampleDrafts.first.title),
        ),
        findsOneWidget,
      );
      // The page draws its own bar, with the open "x".
      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(navClose, findsOneWidget);
    });

    testWidgets('empty: without drafts there is no Continue creating', (
      tester,
    ) async {
      await pumpCreateScreen(tester, config: emptyConfig);

      expect(tester.takeException(), isNull);
      for (final tool in CreateTool.values) {
        expect(toolRow(tool), findsOneWidget, reason: tool.name);
      }
      expect(find.text(CreateScreen.continueTitle), findsNothing);
    });

    testWidgets('error: the pill and the drafts hide, the tools stay', (
      tester,
    ) async {
      await pumpCreateScreen(tester, config: errorConfig);

      expect(tester.takeException(), isNull);
      expect(_pill, findsNothing);
      expect(find.text(CreateScreen.continueTitle), findsNothing);
      for (final tool in CreateTool.values) {
        expect(toolRow(tool), findsOneWidget, reason: tool.name);
      }
    });

    testWidgets('the tools show at once; the pill and the drafts follow', (
      tester,
    ) async {
      const latency = Duration(milliseconds: 500);
      await pumpCreateAlone(
        tester,
        config: const FakeConfig(latency: latency),
        settle: false,
      );

      for (final tool in CreateTool.values) {
        expect(toolRow(tool), findsOneWidget, reason: tool.name);
      }
      expect(_pill, findsNothing);
      expect(find.text(CreateScreen.continueTitle), findsNothing);

      await tester.pump(latency);
      await tester.pumpAndSettle();
      expect(_pill, findsOneWidget);
      expect(find.text(CreateScreen.continueTitle), findsOneWidget);
    });

    for (final size in createSizes) {
      for (final scale in [1.0, largeText]) {
        testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} at '
            'text ×$scale, and the last draft can be reached', (tester) async {
          setTextScale(tester, scale);
          await pumpCreateScreen(tester, size: size);
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(_draftCard(sampleDrafts.last));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(_draftCard(sampleDrafts.last)).bottom,
            lessThanOrEqualTo(tester.getRect(find.byType(AppBottomNav)).top),
          );
        });
      }
    }
  });

  group('CreateScreen (121): where it goes', () {
    testWidgets('Quizzes opens the quiz wizard', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(toolRow(CreateTool.quizzes));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSource);
    });

    testWidgets('the other tools open their coming-soon pages', (tester) async {
      await pumpCreateScreen(tester);
      for (final tool in CreateTool.values) {
        if (tool == CreateTool.quizzes) continue;
        await tester.ensureVisible(toolRow(tool));
        await tester.pumpAndSettle();
        await tester.tap(toolRow(tool));
        await tester.pumpAndSettle();
        expect(location(tester), createToolRoute(tool), reason: tool.name);

        router(tester).pop();
        await tester.pumpAndSettle();
        expect(location(tester), Routes.create, reason: tool.name);
      }
    });

    testWidgets('the talon pill opens the talon credits', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(_pill);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.talonCredits);
    });

    testWidgets('a draft opens the page of its tool', (tester) async {
      await pumpCreateScreen(tester);
      final draft = sampleDrafts.first;
      await tester.ensureVisible(_draftCard(draft));
      await tester.pumpAndSettle();
      await tester.tap(_draftCard(draft));
      await tester.pumpAndSettle();
      expect(location(tester), createToolRoute(draft.tool));
    });

    testWidgets('a double tap opens one page', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(toolRow(CreateTool.flashcards));
      await tester.tap(toolRow(CreateTool.flashcards), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(location(tester), createToolRoute(CreateTool.flashcards));

      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.create);
    });

    testWidgets('the x goes back to the page underneath', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(navClose);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(find.byType(CreateScreen), findsNothing);
    });

    testWidgets('after a deep link the x goes Home', (tester) async {
      await pumpCreateScreen(tester, underneath: false);
      await tester.tap(navClose);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a tab of the bar goes to its root', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(_navLabel('Study'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('coming back from a page reloads the balance', (tester) async {
      await pumpCreateScreen(tester);
      await tester.tap(_pill);
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => container(tester).read(walletRepositoryProvider).earn(talons: 5),
      );

      router(tester).pop();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _pill,
          matching: find.text(CreateTalonPill.labelFor(29)),
        ),
        findsOneWidget,
      );
    });
  });
}
