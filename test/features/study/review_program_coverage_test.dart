import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/review_center_samples.dart';
import 'package:classmeet/data/models/review_center.dart';
import 'package:classmeet/features/study/presentation/screens/review_coverage_screen.dart';
import 'package:classmeet/features/study/presentation/screens/review_program_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// A review center's program and the next mock exam's coverage (GAP-77).

const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

Future<void> _open(
  WidgetTester tester,
  String location, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await pumpHome(tester, config: config, size: size, location: location);
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

ReviewProgram get _far =>
    cpaReviewButuanAt(DateTime(2026, 12, 22)).programs.first;

void main() {
  group('copy', () {
    test('module titles and lines', () {
      final exam = ReviewMockExam(
        id: 'm',
        title: 'Mock board exam 2',
        startsAt: DateTime(2026, 12, 26, 8),
        venue: 'v',
        itemCount: 100,
        coverage: const {'far': 6},
      );
      expect(
        ReviewProgramScreen.moduleTitleOf(_far, 0),
        '1. Conceptual Framework',
      );
      expect(
        ReviewProgramScreen.moduleTitleOf(_far.copyWith(modules: []), 0),
        'Module 1',
      );
      // 40% of 12: four done, the fifth up next.
      expect(_far.modulesDone, 4);
      expect(
        ReviewProgramScreen.moduleLineOf(_far, 0, exam),
        'Done · In Mock board exam 2',
      );
      expect(
        ReviewProgramScreen.moduleLineOf(_far, 4, exam),
        'Up next · In Mock board exam 2',
      );
      expect(ReviewProgramScreen.moduleLineOf(_far, 8, exam), isNull);
    });

    test('coverage lines', () {
      expect(
        ReviewCoverageScreen.rangeOf(_far, 6),
        'Modules 1–6 · 4 of 6 done',
      );
      expect(ReviewCoverageScreen.rangeOf(_far, 1), 'Module 1 · 1 of 1 done');
      expect(ReviewCoverageScreen.totalOf(3, 11), '3 programs · 11 modules');
    });
  });

  group('ReviewProgramScreen', () {
    testWidgets('lists every module of the program', (tester) async {
      await _open(tester, Routes.reviewProgram(cpaReviewButuan, 'far'));
      expect(find.text('FAR · Financial Accounting'), findsOneWidget);
      for (var i = 0; i < 12; i++) {
        await _show(tester, find.byKey(ReviewProgramScreen.moduleKeyOf(i)));
      }
      expect(find.byKey(ReviewProgramScreen.moduleKeyOf(12)), findsNothing);
    });

    testWidgets('an unknown program shows the error', (tester) async {
      await _open(tester, Routes.reviewProgram(cpaReviewButuan, 'nope'));
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('a failed load shows the error', (tester) async {
      await _open(
        tester,
        Routes.reviewProgram(cpaReviewButuan, 'far'),
        config: _error,
      );
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      setTextScale(tester, 1.3);
      await _open(
        tester,
        Routes.reviewProgram(cpaReviewButuan, 'afar'),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ReviewCoverageScreen', () {
    testWidgets('each covered program with its modules', (tester) async {
      await _open(tester, Routes.reviewCenterCoverage(cpaReviewButuan));
      expect(find.text('MOCK BOARD EXAM 2'), findsOneWidget);
      expect(find.text(ReviewCoverageScreen.totalOf(3, 11)), findsOneWidget);
      for (final id in ['far', 'afar', 'tax']) {
        await _show(tester, find.byKey(ReviewCoverageScreen.programKeyOf(id)));
      }
    });

    testWidgets('a module opens its program', (tester) async {
      await _open(tester, Routes.reviewCenterCoverage(cpaReviewButuan));
      await tester.tap(find.textContaining('1. Conceptual Framework'));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewProgramScreen), findsOneWidget);
    });

    testWidgets('a failed load shows the error', (tester) async {
      await _open(
        tester,
        Routes.reviewCenterCoverage(cpaReviewButuan),
        config: _error,
      );
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      setTextScale(tester, 1.3);
      await _open(
        tester,
        Routes.reviewCenterCoverage(cpaReviewButuan),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
