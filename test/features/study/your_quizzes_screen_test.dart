import 'package:classmeet/app.dart';
import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/play/application/generated_quiz_starter.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/study/presentation/screens/your_quizzes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

const _introRow = 'Intro to Computing Quiz${AppInfoRow.chevron}';
const _aiRow = 'Week 2: Number Systems Quiz${AppInfoRow.chevron}';

/// The fake attempts, except that starting a run can be made to fail.
class _FlakyAttempts implements AttemptRepository {
  _FlakyAttempts(this._inner);

  final AttemptRepository _inner;
  bool failStarts = true;
  int starts = 0;

  @override
  Future<Attempt> startAttempt({
    required String quizId,
    required GameMode mode,
    required GameSettings settings,
    AttemptKind kind = AttemptKind.game,
    QuizFormat? format,
    int? total,
  }) async {
    starts++;
    if (failStarts) throw const RepositoryException('start failed');
    return _inner.startAttempt(
      quizId: quizId,
      mode: mode,
      settings: settings,
      kind: kind,
      format: format,
      total: total,
    );
  }

  @override
  Future<Attempt?> startMistakePractice({String? classCode}) =>
      _inner.startMistakePractice(classCode: classCode);

  @override
  Future<Attempt?> startReaderQuiz({
    required String materialId,
    required String text,
  }) => _inner.startReaderQuiz(materialId: materialId, text: text);

  @override
  Future<Attempt> fetchAttempt(String attemptId) =>
      _inner.fetchAttempt(attemptId);

  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) =>
      _inner.recordAnswer(attemptId, answer);

  @override
  Future<Attempt> finishAttempt(String attemptId) =>
      _inner.finishAttempt(attemptId);

  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) =>
      _inner.fetchPreviousAttempt(attemptId);
}

void main() {
  /// The app on the fakes of [config], opened at "Your quizzes" over Study.
  Future<ProviderContainer> pumpQuizzes(
    WidgetTester tester, {
    FakeConfig config = FakeConfig.instant,
    List<Override> overrides = const [],
    Size size = const Size(428, 926),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
        fakeConfigProvider.overrideWithValue(config),
        ...overrides,
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ClassMeetApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Nested under Study: going there puts Study under it.
    container.read(routerProvider).go(Routes.studyQuizzes);
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.uri.toString();

  testWidgets('shows the design copy and one row per quiz (CS5)', (
    tester,
  ) async {
    final container = await pumpQuizzes(tester);
    expect(location(container), Routes.studyQuizzes);
    expect(find.text('Quizzes'), findsOneWidget);
    final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
    expect(
      (card.eyebrow, card.title, card.body),
      ('MY MATERIALS', 'Your quizzes', 'Choose a quiz that’s ready to play.'),
    );
    expect(find.text(_introRow), findsOneWidget);
    expect(find.text('ITE13 · 20 questions'), findsOneWidget);
    expect(find.text(_aiRow), findsOneWidget);
    expect(find.text('ITE13 · AI-generated · 10 questions'), findsOneWidget);
    expect(find.text('Create a quiz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('captions: class, AI-generated or manual, and the count', () {
    const quiz = Quiz(
      id: 'q',
      title: 'T',
      classCode: 'ITE13',
      questionCount: 20,
      difficulty: Difficulty.mixed,
    );
    expect(YourQuizzesScreen.captionOf(quiz), 'ITE13 · 20 questions');
    expect(
      YourQuizzesScreen.captionOf(
        quiz.copyWith(isAiGenerated: true, questionCount: 10),
      ),
      'ITE13 · AI-generated · 10 questions',
    );
    expect(
      YourQuizzesScreen.captionOf(
        quiz.copyWith(classCode: '', isManual: true, questionCount: 1),
      ),
      'Manual quiz · 1 question',
    );
  });

  testWidgets('a game quiz opens its setup (123)', (tester) async {
    final container = await pumpQuizzes(tester);
    await tester.tap(find.text(_introRow));
    await tester.pumpAndSettle();
    expect(location(container), Routes.quizSetup('intro-computing'));
    expect(find.byType(QuizSetupScreen), findsOneWidget);
  });

  testWidgets('the AI quiz starts a generated run, and Exit comes back', (
    tester,
  ) async {
    final container = await pumpQuizzes(tester);
    await tester.tap(find.text(_aiRow));
    await tester.pumpAndSettle();
    expect(location(container), startsWith('/play/run/'));
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Question 1 of 10'), findsOneWidget);
    expect(find.text('AI-generated'), findsOneWidget);
    expect(find.text(QuestionScreen.tapLabel), findsOneWidget);
    expect(
      find.text('What is the decimal value of the binary number 1010?'),
      findsOneWidget,
    );
    final attemptId = location(container).split('/').last;
    final attempt = await container
        .read(attemptRepositoryProvider)
        .fetchAttempt(attemptId);
    expect(attempt.kind, AttemptKind.generated);

    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
    await tester.pumpAndSettle();
    expect(location(container), Routes.studyQuizzes);
    expect(find.byType(YourQuizzesScreen), findsOneWidget);
  });

  testWidgets('Create a quiz opens the quiz wizard (114)', (tester) async {
    final container = await pumpQuizzes(tester);
    await tester.tap(find.text('Create a quiz'));
    await tester.pumpAndSettle();
    expect(location(container), Routes.quizSource);
  });

  testWidgets('a failed start says so and the row tries again', (tester) async {
    late _FlakyAttempts flaky;
    final container = await pumpQuizzes(
      tester,
      overrides: [
        attemptRepositoryProvider.overrideWith((ref) {
          // The real fake, built the way the app builds it.
          final container = ProviderContainer(
            overrides: [
              fakeConfigProvider.overrideWithValue(FakeConfig.instant),
            ],
          );
          ref.onDispose(container.dispose);
          return flaky = _FlakyAttempts(
            container.read(attemptRepositoryProvider),
          );
        }),
      ],
    );
    await tester.tap(find.text(_aiRow));
    await tester.pumpAndSettle();
    expect(location(container), Routes.studyQuizzes);
    expect(
      find.widgetWithText(AppAlert, GeneratedQuizStarter.failureTitle),
      findsOneWidget,
    );

    flaky.failStarts = false;
    await tester.tap(find.text(_aiRow));
    await tester.pumpAndSettle();
    expect(flaky.starts, 2);
    expect(find.byType(QuestionScreen), findsOneWidget);
  });

  testWidgets('no quizzes shows the empty state and Create a quiz', (
    tester,
  ) async {
    await pumpQuizzes(tester, config: _empty);
    expect(
      find.widgetWithText(EmptyState, YourQuizzesScreen.emptyTitle),
      findsOneWidget,
    );
    expect(find.byType(AppInfoRow), findsNothing);
    expect(find.text('Create a quiz'), findsOneWidget);
  });

  testWidgets('a failed load shows an error with a retry', (tester) async {
    await pumpQuizzes(tester, config: _error);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.byType(AppInfoRow), findsNothing);
  });

  testWidgets('fits 360 wide with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpQuizzes(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(find.text(_aiRow), findsOneWidget);
  });
}
