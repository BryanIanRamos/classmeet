import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/presentation/screens/assigned_quiz_start_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// Starts runs only: held by [gate], failed while [fail], and otherwise an
/// assigned run the question page cannot load (its own error state).
class _Starts implements AttemptRepository {
  int calls = 0;
  final kinds = <AttemptKind>[];
  bool fail = true;
  Completer<void>? gate;

  @override
  Future<Attempt> startAttempt({
    required String quizId,
    required GameMode mode,
    required GameSettings settings,
    AttemptKind kind = AttemptKind.game,
    QuizFormat? format,
    int? total,
  }) async {
    calls++;
    kinds.add(kind);
    await gate?.future;
    if (fail) throw const RepositoryException('start failed');
    return Attempt(
      id: 'assigned-1',
      quizId: quizId,
      kind: kind,
      startedAt: DateTime(2026),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Home with the start of Quiz 4 pushed over it.
Future<void> _start(
  WidgetTester tester, {
  _Starts? starts,
  Size size = const Size(428, 926),
}) async {
  await pumpHome(
    tester,
    size: size,
    overrides: [
      if (starts != null) attemptRepositoryProvider.overrideWithValue(starts),
    ],
  );
  unawaited(router(tester).push(Routes.assignedQuiz(normalizationQuizId)));
  if (starts?.gate != null) {
    // The loader spins until the start is let go.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  } else {
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadAppFonts);

  test('the path', () {
    expect(Routes.assignedQuiz('ite13-quiz-4'), '/play/assigned/ite13-quiz-4');
  });

  testWidgets('starts the assigned run and hands over to question 1', (
    tester,
  ) async {
    await _start(tester);
    expect(find.byType(AssignedQuizStartScreen), findsNothing);
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Sample question 1 of 2'), findsOneWidget);
    expect(
      find.text('What is the main purpose of database normalization?'),
      findsOneWidget,
    );
    expect(location(tester), startsWith('/play/run/'));

    // The question replaced the start page: Back (and Leave) returns to
    // Home.
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.home);
  });

  testWidgets('waits under a loader, then a failed start retries', (
    tester,
  ) async {
    final starts = _Starts()..gate = Completer<void>();
    await _start(tester, starts: starts);
    expect(find.text(AssignedQuizStartScreen.title), findsOneWidget);
    expect(find.byType(AppLoader), findsOneWidget);
    expect(starts.kinds, [AttemptKind.assigned]);

    starts.gate!.complete();
    starts.gate = null;
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(starts.calls, 1);

    starts.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(starts.calls, 2);
    expect(find.byType(AssignedQuizStartScreen), findsNothing);
    expect(location(tester), Routes.question('assigned-1'));
  });

  testWidgets('Back on a failed start returns to Home', (tester) async {
    await _start(tester, starts: _Starts());
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.home);
  });

  testWidgets('a deep link starts too, and Back goes to Play', (tester) async {
    await pumpHome(tester);
    router(tester).go(Routes.assignedQuiz(normalizationQuizId));
    await tester.pumpAndSettle();
    expect(find.text('Sample question 1 of 2'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.play);
  });

  testWidgets('the error page fits 360 wide with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _start(tester, starts: _Starts(), size: const Size(360, 640));
    expect(find.byType(ErrorState), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
