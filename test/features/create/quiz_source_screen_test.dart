import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_checkbox.dart';
import 'package:classmeet/core/widgets/selection/app_radio.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_cost_card.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_option_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_wizard_helpers.dart';

class _FailsOnce implements MaterialRepository {
  int calls = 0;

  @override
  Future<List<StudyMaterial>> fetchMaterials({
    String? classId,
    MaterialKind? kind,
  }) async {
    if (++calls == 1) throw const RepositoryException('materials');
    return [
      StudyMaterial(
        id: 'a',
        title: 'Alpha',
        week: 7,
        kind: MaterialKind.reviewer,
        source: MaterialSource.pdf,
        createdAt: DateTime(2026),
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AppButton _continue(WidgetTester tester) =>
    tester.widget<AppButton>(find.byKey(const ValueKey('step-primary')));

Iterable<String> _selected(WidgetTester tester) => tester
    .widgetList<QuizOptionCard>(find.byType(QuizOptionCard))
    .where((c) => c.selected)
    .map((c) => c.label);

void main() {
  group('QuizSourceScreen (114)', () {
    testWidgets('shows the step, the reviewers and the cost', (tester) async {
      await pumpWizard(tester, Routes.quizSource);
      expect(find.text('Create quiz'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Source material'), findsOneWidget);
      expect(find.text('Choose the material you want to use'), findsOneWidget);
      for (final title in [
        'Week 1: Computer Basics',
        'Week 2: Number Systems',
        'Week 3: Hardware',
        'Week 4: Software',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(_selected(tester), ['Week 1: Computer Basics']);
      expect(find.text('Estimated cost'), findsOneWidget);
      expect(find.text('Available credits: 24 Talons'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('picking one moves the choice; Continue goes to step 2', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizSource);
      await tester.tap(find.text('Week 3: Hardware'));
      await tester.pumpAndSettle();
      expect(_selected(tester), ['Week 3: Hardware']);
      expect(draftOf(tester).setup.sourceMaterialId, 'week-3');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
      // Back keeps the choice.
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(_selected(tester), ['Week 3: Hardware']);
    });

    testWidgets('a new wizard starts over', (tester) async {
      await pumpWizard(tester, Routes.quizSource);
      await tester.tap(find.text('Week 3: Hardware'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      router(tester).push(Routes.quizSource).ignore();
      await tester.pumpAndSettle();
      expect(_selected(tester), ['Week 1: Computer Basics']);
    });

    testWidgets('the cards are as designed', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                for (final kind in QuizOptionKind.values)
                  for (final selected in [true, false])
                    QuizOptionCard(
                      label: 'A',
                      kind: kind,
                      selected: selected,
                      onTap: () {},
                    ),
              ],
            ),
          ),
        ),
      );
      final cards = find.byType(QuizOptionCard);
      for (var i = 0; i < 4; i++) {
        expect(tester.getSize(cards.at(i)).height, 50, reason: 'card $i');
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(of: cards.at(i), matching: find.byType(DecoratedBox))
              .first,
        );
        final look = box.decoration as BoxDecoration;
        expect(look.color, i.isEven ? AppColors.sage50 : AppColors.grey50);
        expect(look.border!.top.color, AppColors.sage500);
      }
      expect(find.byType(AppRadio<bool>), findsNWidgets(2));
      expect(find.byType(AppCheckbox), findsNWidgets(2));
    });

    testWidgets('a card is a radio for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpWizard(tester, Routes.quizSource);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Week 2: Number Systems')),
        isSemantics(
          label: 'Week 2: Number Systems',
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('no reviewers: an empty state leads to Add reviewer', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizSource, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.byType(QuizEstimatedCostCard), findsNothing);
      expect(_continue(tester).onPressed, isNull);
      await tester.tap(find.text('Add reviewer'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.addReviewer);
    });

    testWidgets('a failed load can be retried', (tester) async {
      final materials = _FailsOnce();
      await pumpWizard(
        tester,
        Routes.quizSource,
        overrides: [materialRepositoryProvider.overrideWithValue(materials)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
      await tester.tap(
        find.descendant(
          of: find.byType(ErrorState),
          matching: find.byType(AppButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Week 7: Alpha'), findsOneWidget);
      expect(_continue(tester).onPressed, isNotNull);
    });

    for (final size in wizardSizes) {
      testWidgets('no overflow at $size', (tester) async {
        await pumpWizard(tester, Routes.quizSource, size: size);
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('availableLabel', () {
    expect(
      QuizEstimatedCostCard.availableLabel(24),
      'Available credits: 24 Talons',
    );
    expect(
      QuizEstimatedCostCard.availableLabel(1),
      'Available credits: 1 Talon',
    );
  });
}
