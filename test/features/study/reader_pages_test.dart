import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/features/study/application/reader_pages_providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_summary_screen.dart';
import 'package:classmeet/features/study/presentation/screens/worked_example_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

final _summary = Routes.readerSummary('week-1');
final _example = Routes.readerExample('week-1');

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<AppInfoRow>(find.byType(AppInfoRow)))
    (row.title, row.caption),
];

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// Opens the week-1 reader, then [location] over it.
Future<void> _overReader(WidgetTester tester, String location) async {
  await pumpHome(tester, location: Routes.reader('week-1'));
  router(tester).push(location).ignore();
  await tester.pumpAndSettle();
}

StudyMaterial _material(String id) => StudyMaterial(
  id: id,
  title: 'Computer Basics',
  week: 1,
  kind: MaterialKind.reviewer,
  source: MaterialSource.pdf,
  createdAt: evening,
);

void main() {
  setUpAll(loadAppFonts);

  group('CS10 summary', () {
    testWidgets('the week-1 summary: card, three points, Back to reader', (
      tester,
    ) async {
      await pumpHome(tester, location: _summary);
      expect(find.byType(ReaderSummaryScreen), findsOneWidget);
      // The bar and the card both read the reviewer's title.
      expect(find.text('Computer Basics'), findsNWidgets(2));
      for (final text in [
        'WEEK 1 · SUMMARY',
        'Review the essentials from the Week 1 reviewer.',
        'Back to reader',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        find.descendant(
          of: find.byType(AppStatusCard),
          matching: find.byIcon(AppIcons.bookOpen),
        ),
        findsOneWidget,
      );
      expect(_rows(tester), [
        for (final p in sampleWeek1Summary.points) (p.title, p.detail),
      ]);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: _summary);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 106));
      final rows = find.byType(AppInfoRow);
      var top = card.bottom + 20;
      for (final (i, height) in [69.0, 85.0, 85.0].indexed) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, Size(380, height), reason: 'row $i');
        top = rect.bottom + 10;
      }
    });

    testWidgets('a reviewer without a week: SUMMARY, its sections', (
      tester,
    ) async {
      await pumpHome(
        tester,
        location: Routes.readerSummary('data-structures-reviewer'),
      );
      expect(find.text(ReaderSummaryScreen.eyebrowKind), findsOneWidget);
      expect(find.text(genericSummaryIntro), findsOneWidget);
      expect(_rows(tester), [
        (
          'Stacks and queues',
          'A stack is last in, first out: the newest item is removed first.',
        ),
      ]);
    });

    testWidgets('empty: the provisional empty state', (tester) async {
      await pumpHome(tester, config: emptyConfig, location: _summary);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(ReaderSummaryScreen.emptyTitle), findsOneWidget);
      expect(find.byType(AppInfoRow), findsNothing);
    });

    testWidgets('a failed load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: _summary,
        overrides: [
          readerSummaryProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            return (material: _material(id), summary: sampleWeek1Summary);
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(ReaderSummaryScreen.fallbackTitle), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(AppInfoRow), findsNWidgets(3));
    });

    testWidgets('Back to reader pops to the reader under it', (tester) async {
      await _overReader(tester, _summary);
      await _tap(tester, ReaderSummaryScreen.backLabel);
      expect(location(tester), Routes.reader('week-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      // The reader was pushed over Home.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Back opens the reader when it is not under', (tester) async {
      await pumpHome(tester, location: _summary);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('week-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);
    });
  });

  group('CS11 worked example', () {
    testWidgets('week 1: card, numbered steps, Back to reader', (tester) async {
      await pumpHome(tester, location: _example);
      expect(find.byType(WorkedExampleScreen), findsOneWidget);
      for (final text in [
        'Computer Basics',
        'WEEK 1 · WORKED EXAMPLE',
        'From keystroke to screen',
        'Typing a letter shows how input, processing, and output work '
            'together.',
        'Back to reader',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(_rows(tester), [
        ('01 · Input', 'You press a key on the keyboard.'),
        ('02 · Processing', 'The computer interprets the keystroke.'),
        ('03 · Output', 'The display shows the letter.'),
      ]);
    });

    test('step titles are numbered with two digits', () {
      expect(WorkedExampleScreen.stepTitle(0, 'Input'), '01 · Input');
      expect(WorkedExampleScreen.stepTitle(11, 'Done'), '12 · Done');
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: _example);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 126));
      final rows = find.byType(AppInfoRow);
      var top = card.bottom + 20;
      for (var i = 0; i < 3; i++) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, const Size(380, 69), reason: 'row $i');
        top = rect.bottom + 10;
      }
    });

    testWidgets('a reviewer without an example: the empty state', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.readerExample('week-2'));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(WorkedExampleScreen.emptyTitle), findsOneWidget);
      expect(find.byType(AppStatusCard), findsNothing);
      expect(find.text('Back to reader'), findsOneWidget);
    });

    testWidgets('error scenario: retryable, and Back to reader', (
      tester,
    ) async {
      await pumpHome(tester, config: errorConfig, location: _example);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(WorkedExampleScreen.fallbackTitle), findsOneWidget);
      await _tap(tester, WorkedExampleScreen.backLabel);
      expect(location(tester), Routes.reader('week-1'));
    });

    testWidgets('a failed load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: _example,
        overrides: [
          workedExampleProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            return (material: _material(id), example: sampleWeek1Example);
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.byType(AppInfoRow), findsNWidgets(3));
    });
  });

  group('sizes', () {
    for (final location in [_summary, _example]) {
      for (final size in const [Size(360, 640), Size(320, 568)]) {
        testWidgets('$location fits ${size.width.round()} wide, large text', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpHome(tester, size: size, location: location);
          expect(find.byType(AppInfoRow), findsNWidgets(3));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
