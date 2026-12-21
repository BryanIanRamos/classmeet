import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/layout/app_sheet.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/planner/presentation/widgets/plan_row.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/streak_run_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/streak_run_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Streak Run (PP6) and its results (PP7).

const _quiz = 'intro-computing';
final _route = Routes.streakRun(_quiz);
final _questions = sampleIntroComputingQuestions;

/// The [Semantics] widget with [label].
Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  bool clock = false,
}) async {
  useSize(tester, const Size(428, 926));
  // A fresh scope each time: the navigator key is shared by every test.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: _route,
    overrides: [streakRunClockProvider.overrideWithValue(clock)],
  );
}

StreakRunController _ctl(WidgetTester tester) =>
    container(tester).read(streakRunControllerProvider(_quiz).notifier);

StreakRunState _run(WidgetTester tester) =>
    container(tester).read(streakRunControllerProvider(_quiz)).requireValue;

/// Taps the answer of the current question: the right one, or a wrong one;
/// then waits for the next question.
Future<void> _answer(WidgetTester tester, {required bool right}) async {
  final q = _run(tester).question;
  final wrong = q.correctIndex == 0 ? 1 : 0;
  await tester.tap(find.text(q.options[right ? q.correctIndex : wrong]));
  await tester.pump();
  await tester.pump(StreakRunScreen.feedbackDelay);
  await tester.pumpAndSettle();
}

/// Pumps the run alone at [size] and [textScale].
Future<ProviderContainer> _pumpAlone(
  WidgetTester tester, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      streakRunClockProvider.overrideWithValue(false),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const StreakRunScreen(quizId: _quiz),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUpAll(loadAppFonts);

  group('StreakRunScreen (PP6): the run', () {
    testWidgets('shows lives, the clock, the question and answers', (
      tester,
    ) async {
      await _open(tester);

      expect(_label('3 lives left'), findsOneWidget);
      expect(find.text('0 XP'), findsOneWidget);
      expect(find.text('15 seconds left · 1 of 20'), findsOneWidget);
      expect(find.text(_questions.first.prompt), findsOneWidget);
      for (final option in _questions.first.options) {
        expect(find.text(option), findsOneWidget);
      }
      for (final power in StreakPower.values) {
        expect(find.text(power.label), findsOneWidget);
      }
      expect(find.text('10 pts'), findsNWidgets(3));
      expect(find.textContaining('Combo'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a right answer shows, then the next question comes', (
      tester,
    ) async {
      await _open(tester);
      final q = _questions.first;
      await tester.tap(find.text(q.options[q.correctIndex]));
      await tester.pump();
      expect(_label('${q.options[q.correctIndex]}, correct'), findsOneWidget);

      await tester.pump(StreakRunScreen.feedbackDelay);
      await tester.pumpAndSettle();
      expect(find.text(_questions[1].prompt), findsOneWidget);
      expect(find.text('5 XP'), findsOneWidget);
      expect(find.text('15 seconds left · 2 of 20'), findsOneWidget);
    });

    testWidgets('two right answers show the combo', (tester) async {
      await _open(tester);
      await _answer(tester, right: true);
      await _answer(tester, right: true);
      expect(find.text('Combo x2'), findsOneWidget);
      expect(find.text('15 XP'), findsOneWidget);
    });

    testWidgets('a wrong answer marks it, shows the right one, costs a life', (
      tester,
    ) async {
      await _open(tester);
      final q = _questions.first;
      await tester.tap(find.text(q.options[0]));
      await tester.pump();
      expect(_label('${q.options[0]}, wrong'), findsOneWidget);
      expect(_label('${q.options[q.correctIndex]}, correct'), findsOneWidget);
      expect(_label('2 lives left'), findsOneWidget);
      await tester.pump(StreakRunScreen.feedbackDelay);
      await tester.pumpAndSettle();
    });

    testWidgets('the clock counts down and runs out', (tester) async {
      await _open(tester, clock: true);
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('9 seconds left · 1 of 20'), findsOneWidget);

      await tester.pump(const Duration(seconds: 9));
      expect(_label('2 lives left'), findsOneWidget);
      await tester.pump(StreakRunScreen.feedbackDelay);
      await tester.pump();
      expect(find.text(_questions[1].prompt), findsOneWidget);
      // Stops the clock.
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a power-up spends points and is used once', (tester) async {
      await _open(tester);
      await _answer(tester, right: true);
      await tester.tap(find.text(StreakPower.fiftyFifty.label));
      await tester.pumpAndSettle();
      expect(find.text('4 XP'), findsOneWidget);
      final q = _questions[1];
      final removed = _run(tester).hidden.map((i) => q.options[i]);
      for (final option in removed) {
        expect(_label('$option, removed'), findsOneWidget);
      }
      // A second tap does nothing: it is used.
      await tester.tap(find.text(StreakPower.fiftyFifty.label));
      await tester.pumpAndSettle();
      expect(find.text('4 XP'), findsOneWidget);
    });

    testWidgets('Skip moves on without a miss', (tester) async {
      await _open(tester);
      await _answer(tester, right: true);
      await tester.tap(find.text(StreakPower.skip.label));
      await tester.pumpAndSettle();
      expect(find.text(_questions[2].prompt), findsOneWidget);
      expect(_label('3 lives left'), findsOneWidget);
    });

    testWidgets('the close button asks before quitting the run', (
      tester,
    ) async {
      await _open(tester);
      await _answer(tester, right: true);
      await tester.tap(find.byTooltip(StreakRunScreen.closeLabel));
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsOneWidget);
      expect(find.text(StreakRunScreen.leaveTitle), findsOneWidget);
      expect(find.text(StreakRunScreen.leaveBody), findsOneWidget);

      // Stay keeps the run as it was.
      await tester.tap(find.byKey(LeaveGameSheet.stayKey));
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(find.text(_questions[1].prompt), findsOneWidget);
      expect(location(tester), _route);

      await tester.tap(find.byTooltip(StreakRunScreen.closeLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StreakRunScreen.quitLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Back asks too, and the clock waits meanwhile', (tester) async {
      await _open(tester, clock: true);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LeaveGameSheet), findsOneWidget);
      expect(location(tester), _route);

      await tester.pump(const Duration(seconds: 20));
      expect(_run(tester).lives, 3, reason: 'no question timed out');

      await tester.tap(find.byKey(LeaveGameSheet.stayKey));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(find.text(_questions.first.prompt), findsOneWidget);
      // Stops the clock.
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a finished run leaves without asking', (tester) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
      }
      expect(find.text(StreakRunScreen.outOfLivesTitle), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(location(tester), Routes.home);
    });
  });

  group('StreakRunScreen (PP7): results', () {
    testWidgets('out of lives: the results with the missed questions', (
      tester,
    ) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
      }

      expect(find.text(StreakRunScreen.outOfLivesTitle), findsOneWidget);
      expect(_label('0 Score'), findsOneWidget);
      expect(_label('x0 Best combo'), findsOneWidget);
      expect(_label('+0 XP'), findsOneWidget);
      expect(find.text('0 XP converted to 0 study points'), findsOneWidget);
      expect(
        find.text('Daily goal: beat your best score (1,180)'),
        findsOneWidget,
      );
      expect(find.text('Missed (3)'), findsOneWidget);
      expect(
        find.widgetWithText(PlanRow, StreakRunScreen.missedLine),
        findsNWidgets(3),
      );
      expect(find.text(StreakRunScreen.reviewLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a missed question opens its explanation', (tester) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
      }
      final q = _questions.first;
      await tester.tap(find.widgetWithText(PlanRow, q.topic ?? q.prompt).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsOneWidget);
      expect(find.text(StreakMissedSheet.yourAnswerTitle), findsOneWidget);
      final picked = q.options[q.correctIndex == 0 ? 1 : 0];
      expect(
        find.descendant(of: find.byType(AppSheet), matching: find.text(picked)),
        findsOneWidget,
      );
      expect(find.text(q.options[q.correctIndex]), findsOneWidget);
      expect(find.text(q.explanation!), findsOneWidget);
    });

    testWidgets('a full run: complete, a new best, no review', (tester) async {
      await _open(tester);
      final ctl = _ctl(tester);
      for (var i = 0; i < _questions.length; i++) {
        ctl.answer(_run(tester).question.correctIndex);
        await ctl.next();
      }
      await tester.pumpAndSettle();

      expect(find.text(StreakRunScreen.completeTitle), findsOneWidget);
      expect(_label('4,500 Score'), findsOneWidget);
      expect(_label('x20 Best combo'), findsOneWidget);
      expect(find.text('450 XP converted to 45 study points'), findsOneWidget);
      expect(find.text('New best score! You beat 1,180.'), findsOneWidget);
      expect(find.text('Missed (0)'), findsOneWidget);
      expect(find.text(StreakRunScreen.noMissed), findsOneWidget);
      expect(find.text(StreakRunScreen.reviewLabel), findsNothing);
    });

    testWidgets('Review missed opens the Mistake bank', (tester) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
      }
      await tester.tap(find.text(StreakRunScreen.reviewLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
    });

    testWidgets('Play again starts a new run', (tester) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
      }
      await tester.tap(find.text(StreakRunScreen.playAgainLabel));
      await tester.pumpAndSettle();
      expect(find.text(_questions.first.prompt), findsOneWidget);
      expect(_label('3 lives left'), findsOneWidget);
    });

    test('numbers are grouped by thousands', () {
      expect(StreakRunScreen.grouped(0), '0');
      expect(StreakRunScreen.grouped(999), '999');
      expect(StreakRunScreen.grouped(1240), '1,240');
      expect(StreakRunScreen.grouped(1234567), '1,234,567');
    });
  });

  group('StreakRunScreen: scenarios', () {
    testWidgets('empty: no questions to play', (tester) async {
      await _open(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(StreakRunScreen.noQuestionsTitle), findsOneWidget);
    });

    testWidgets('error: the error state with a retry', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('StreakRunScreen: layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            final container = await _pumpAlone(
              tester,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);

            final ctl = container.read(
              streakRunControllerProvider(_quiz).notifier,
            );
            for (var i = 0; i < 3; i++) {
              final q = container
                  .read(streakRunControllerProvider(_quiz))
                  .requireValue
                  .question;
              ctl.answer(q.correctIndex == 0 ? 1 : 0);
              await ctl.next();
            }
            await tester.pumpAndSettle();
            expect(find.text(StreakRunScreen.outOfLivesTitle), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
