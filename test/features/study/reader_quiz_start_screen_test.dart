import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_quiz_start_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

const _sentence = 'For example, typing on a keyboard provides input.';

/// Answers "Quiz me" only: held by [gate], failed while [fail], and with no
/// question otherwise.
class _Starts implements AttemptRepository {
  int calls = 0;
  final texts = <String>[];
  bool fail = true;
  Completer<void>? gate;

  @override
  Future<Attempt?> startReaderQuiz({
    required String materialId,
    required String text,
  }) async {
    calls++;
    texts.add(text);
    await gate?.future;
    if (fail) throw const RepositoryException('start failed');
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The reader of [materialId] with "Quiz me" on [_sentence] pushed over it.
Future<void> _quizMe(
  WidgetTester tester, {
  String materialId = 'week-1',
  _Starts? starts,
  Size size = const Size(428, 926),
}) async {
  await pumpHome(
    tester,
    size: size,
    location: Routes.reader(materialId),
    overrides: [
      if (starts != null) attemptRepositoryProvider.overrideWithValue(starts),
    ],
  );
  unawaited(
    router(tester).push(Routes.readerQuizMe(materialId, text: _sentence)),
  );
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

  test('the path carries the sentence', () {
    expect(Routes.readerQuizMe('week-1'), '/study/reader/week-1/quiz-me');
    expect(
      Routes.readerQuizMe('week-1', text: ''),
      '/study/reader/week-1/quiz-me',
    );
    final path = Routes.readerQuizMe('week-1', text: 'Input & output?');
    expect(Uri.parse(path).queryParameters['text'], 'Input & output?');
  });

  testWidgets('starts the quiz and hands over to its question', (tester) async {
    await _quizMe(tester);
    expect(find.byType(ReaderQuizStartScreen), findsNothing);
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Quick practice'), findsOneWidget);
    expect(
      find.text('Which device is used to enter text into a computer?'),
      findsOneWidget,
    );
    expect(location(tester), startsWith('/play/run/'));

    // The question replaced the start page: Back returns to the reader.
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.reader('week-1'));
    expect(find.byType(ReaderScreen), findsOneWidget);
  });

  testWidgets('waits under a loader, then a failed start retries', (
    tester,
  ) async {
    final starts = _Starts()..gate = Completer<void>();
    await _quizMe(tester, starts: starts);
    expect(find.text(ReaderQuizStartScreen.title), findsOneWidget);
    expect(find.byType(AppLoader), findsOneWidget);
    expect(starts.texts, [_sentence]);

    starts.gate!.complete();
    starts.gate = null;
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(starts.calls, 1);

    starts.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(starts.calls, 2);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.text(ReaderQuizStartScreen.emptyTitle), findsOneWidget);
  });

  testWidgets('with no question, leads back to the reader', (tester) async {
    await _quizMe(tester, materialId: 'week-3');
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text(ReaderQuizStartScreen.emptyTitle), findsOneWidget);
    expect(find.text(ReaderQuizStartScreen.emptyMessage), findsOneWidget);
    await tester.tap(find.text(ReaderQuizStartScreen.emptyAction));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.reader('week-3'));
  });

  testWidgets('a deep link without a sentence still starts', (tester) async {
    await pumpHome(tester);
    router(tester).go(Routes.readerQuizMe('week-1'));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Quick practice'), findsOneWidget);
  });

  for (final (name, material, starts) in [
    ('error', 'week-1', _Starts()),
    ('empty', 'week-3', null),
  ]) {
    testWidgets('the $name page fits 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _quizMe(
        tester,
        materialId: material,
        starts: starts,
        size: const Size(360, 640),
      );
      expect(
        find.byType(name == 'error' ? ErrorState : EmptyState),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
