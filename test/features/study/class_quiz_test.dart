import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/class_samples.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/widgets/icon_note_row.dart';
import 'package:classmeet/features/study/presentation/screens/class_quiz_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_fonts.dart';
import 'classes_test_helpers.dart';

/// A Tuesday afternoon: the recap is due tonight, Quiz 4 on Friday.
final _now = DateTime(2026, 12, 8, 15, 30);

String _quiz(String id) => Routes.classQuiz('ite13', id);

/// Opens [open] over the class page, or, with [deepLink], starts on it.
Future<GoRouter> _pump(
  WidgetTester tester, {
  required String open,
  bool deepLink = false,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? open : Routes.classPage('ite13'),
    routes: [
      GoRoute(
        path: '/study/class/:classId',
        builder: (_, state) => RouteStub(
          'class ${state.pathParameters['classId']} '
          '${state.uri.queryParameters['tab']}',
        ),
      ),
      GoRoute(
        path: '/study/class/:classId/quiz/:classQuizId',
        builder: (_, state) => ClassQuizScreen(
          classId: state.pathParameters['classId']!,
          classQuizId: state.pathParameters['classQuizId']!,
        ),
      ),
      GoRoute(
        path: '/play/assigned/:quizId',
        builder: (_, state) =>
            RouteStub('assigned ${state.pathParameters['quizId']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        clockProvider.overrideWithValue(() => _now),
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (!deepLink) {
    await tester.pumpAndSettle();
    router.push<void>(open).ignore();
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return router;
}

Finder get _start => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == ClassQuizScreen.startLabel,
);

AppButton _startButton(WidgetTester tester) => tester.widget<AppButton>(_start);

void main() {
  setUpAll(loadAppFonts);

  group('CF5 assigned quiz', () {
    testWidgets('a graded, timed quiz as drawn', (tester) async {
      await _pump(tester, open: _quiz(ite13Quiz4Id));
      for (final text in [
        'Quiz 4',
        'Graded · ITE13',
        'Quiz 4: Normalization',
        'Prof. Rhea Santos · Due Fri, Dec 11, 11:59 PM',
        '20',
        'Items',
        '30 min',
        'Time limit',
        '1',
        'Attempts',
        'Set by your teacher',
        'Counts toward your class standing',
        'Your score goes to Prof. Santos',
        'Right answers and comments unlock after the due date',
        "So answers don't spread while the quiz is open",
        'Questions and choices are shuffled',
        'The timer keeps running if you leave the app',
        ClassQuizScreen.practiceNote,
        'Start quiz',
        "You can't pause once you start.",
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        tester
            .widgetList<IconNoteRow>(find.byType(IconNoteRow))
            .map((r) => r.icon),
        [
          AppIcons.trophy,
          AppIcons.lockKeyhole,
          AppIcons.shuffle,
          AppIcons.timer,
        ],
      );
      expect(_startButton(tester).onPressed, isNotNull);
    });

    testWidgets('geometry at 428: 20 in, 14 apart, Start pinned', (
      tester,
    ) async {
      await _pump(tester, open: _quiz(ite13Quiz4Id));
      final chip = tester.getRect(find.text('Graded · ITE13'));
      expect(chip.left, 20 + 10);
      final title = tester.getRect(find.text('Quiz 4: Normalization'));
      expect(title.left, 20);
      final tiles = [
        for (final label in ['Items', 'Time limit', 'Attempts'])
          tester.getRect(
            find
                .ancestor(
                  of: find.text(label),
                  matching: find.byType(Container),
                )
                .first,
          ),
      ];
      expect(tiles.first.left, 20);
      expect(tiles.last.right, closeTo(408, 0.01));
      for (final tile in tiles) {
        expect(tile.width, closeTo((388 - 2 * 10) / 3, 0.01));
      }
      expect(tiles[1].left, tiles[0].right + 10);

      final start = tester.getRect(_start);
      expect((start.left, start.width), (20, 388));
      final note = tester.getRect(find.text("You can't pause once you start."));
      expect(note.top, start.bottom + 14);
      expect(note.bottom, 926 - 16);
    });

    testWidgets('a practice quiz without a limit (GAP-61)', (tester) async {
      await _pump(tester, open: _quiz(ite13RecapQuizId));
      for (final text in [
        'Recap quiz',
        'Practice · ITE13',
        'Recap quiz: Normalization',
        'Prof. Rhea Santos · Due Tue, Dec 8, 11:59 PM',
        '5',
        'None',
        'Unlimited',
        "Doesn't count toward your class standing",
        'Practice set by Prof. Santos',
        'Right answers and comments show as you go',
        'Questions and choices are shuffled',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        find.text('The timer keeps running if you leave the app'),
        findsNothing,
      );
      expect(find.text(ClassQuizScreen.noPauseNote), findsNothing);
      expect(_startButton(tester).onPressed, isNotNull);
    });

    testWidgets('Start quiz plays the quiz (AQ1)', (tester) async {
      final router = await _pump(tester, open: _quiz(ite13Quiz4Id));
      await tester.tap(_start);
      await tester.pumpAndSettle();
      expect(location(router), Routes.assignedQuiz(normalizationQuizId));
    });

    testWidgets('a quiz already done or missed cannot start', (tester) async {
      await _pump(tester, open: _quiz(ite13Quiz3Id));
      expect(find.text('Quiz 3: ER diagrams'), findsOneWidget);
      expect(_startButton(tester).onPressed, isNull);

      await _pump(tester, open: _quiz('ite13-long-quiz-2'));
      expect(_startButton(tester).onPressed, isNull);
    });

    testWidgets('Back pops to the class page', (tester) async {
      final router = await _pump(tester, open: _quiz(ite13Quiz4Id));
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(router), Routes.classPage('ite13'));
    });

    testWidgets('Back from a deep link opens the class quizzes (CF4)', (
      tester,
    ) async {
      final router = await _pump(
        tester,
        open: _quiz(ite13Quiz4Id),
        deepLink: true,
      );
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(router), Routes.classPage('ite13', tab: 'quizzes'));
    });
  });

  group('CF5 states', () {
    testWidgets('loads behind a loader, Start off meanwhile', (tester) async {
      await _pump(
        tester,
        open: _quiz(ite13Quiz4Id),
        config: const FakeConfig(latency: Duration(seconds: 2)),
        settle: false,
      );
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_startButton(tester).onPressed, isNull);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Quiz 4: Normalization'), findsOneWidget);
    });

    testWidgets('an unknown quiz shows the error state', (tester) async {
      await _pump(tester, open: _quiz('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_startButton(tester).onPressed, isNull);
    });

    testWidgets('a failing load shows the error state', (tester) async {
      await _pump(tester, open: _quiz(ite13Quiz4Id), config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(320, 640), 1.3),
    ]) {
      testWidgets('fits at ${size.width.toInt()} × $scale', (tester) async {
        await _pump(
          tester,
          open: _quiz(ite13Quiz4Id),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await tester.dragUntilVisible(
          find.text(ClassQuizScreen.practiceNote),
          find.byType(ListView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('logic', () {
    test('the bar reads the part before the colon', () {
      final quizzes = ite13Quizzes(_now);
      expect(ClassQuizScreen.shortTitleOf(quizzes[1]), 'Quiz 4');
      expect(
        ClassQuizScreen.shortTitleOf(quizzes[1].copyWith(title: 'Pop quiz')),
        'Pop quiz',
      );
    });

    test('a teacher signs with the title and last name', () {
      expect(
        ClassQuizScreen.shortTeacherOf('Prof. Rhea Santos'),
        'Prof. Santos',
      );
      expect(ClassQuizScreen.shortTeacherOf('Dave Ramos'), 'Dave Ramos');
      expect(
        ClassQuizScreen.shortTeacherOf('Rhea Mae Santos'),
        'Rhea Mae Santos',
      );
    });

    test('the meta line drops a missing due date', () {
      final quiz3 = ite13Quizzes(_now)[2];
      expect(
        ClassQuizScreen.metaOf(quiz3, sampleClasses.first),
        'Prof. Rhea Santos',
      );
    });
  });
}
