/// Shared helpers for the question screen (124-126, 129) tests: an attempt
/// repository whose saves can be counted, held and failed, quiz and comment
/// repositories that serve what a test needs, the function that opens a run on
/// top of the signed-in app, and finders for the options and buttons.
library;

import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/comment_repository.dart';
import 'package:classmeet/data/repositories/quiz_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/quiz_run_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

export '../home/home_test_helpers.dart'
    show container, emptyConfig, errorConfig, location, pumpHome, router;

/// The smallest phone the app supports and the design's phone.
const questionSizes = [Size(360, 640), Size(428, 926)];

/// The system font size the layouts are also checked at.
const questionLargeText = 1.3;

/// The id of the run every test opens.
const runId = 'run';

/// The right option of the sample quiz's first question is "Central
/// Processing Unit" (index 1); these are its other options.
const wrongOption = 'Monitor';
const rightOption = 'Central Processing Unit';
const otherOptions = ['Hard drive', 'Keyboard'];

/// What the stub throws when a call is made to fail.
const stubFailure = RepositoryException('stub failure');

/// A run on the sample quiz that has not started: every heart, no answers.
Attempt newAttempt({
  String quizId = 'intro-computing',
  AttemptKind kind = AttemptKind.game,
  GameMode mode = GameMode.reviewerQuest,
  GameSettings settings = const GameSettings(),
  int hearts = Attempt.maxHearts,
  List<AnswerRecord> answers = const [],
  DateTime? finishedAt,
  int total = 20,
}) => Attempt(
  id: runId,
  quizId: quizId,
  kind: kind,
  mode: mode,
  settings: settings,
  answers: answers,
  heartsLeft: hearts,
  startedAt: DateTime(2026),
  finishedAt: finishedAt,
  total: total,
);

/// An attempt repository holding one run, which records answers like the fake
/// (a wrong one costs a heart, a reveal does not), and can be held ([gate]),
/// failed ([fail], [failFetch]) and counted ([recorded], [finishes]).
class QuestionAttempts implements AttemptRepository {
  QuestionAttempts(this.attempt);

  Attempt attempt;
  final recorded = <AnswerRecord>[];
  int fetches = 0;
  int finishes = 0;

  /// Saving an answer and ending the run fail.
  bool fail = false;

  /// Loading the run fails.
  bool failFetch = false;

  /// While set, every save waits for it.
  Completer<void>? gate;

  /// While set, loading the run waits for it.
  Completer<void>? fetchGate;

  Future<void> _wait() async {
    await gate?.future;
    if (fail) throw stubFailure;
  }

  @override
  Future<Attempt> fetchAttempt(String attemptId) async {
    fetches++;
    await fetchGate?.future;
    if (failFetch) throw stubFailure;
    return attempt;
  }

  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) async {
    await _wait();
    recorded.add(answer);
    return attempt = attempt.copyWith(
      answers: [
        for (final a in attempt.answers)
          if (a.questionId != answer.questionId) a,
        answer,
      ],
      heartsLeft:
          attempt.kind.hasHearts && !answer.isCorrect && !answer.wasRevealed
          ? attempt.heartsLeft - 1
          : attempt.heartsLeft,
    );
  }

  @override
  Future<Attempt> finishAttempt(String attemptId) async {
    await _wait();
    finishes++;
    return attempt = attempt.copyWith(
      finishedAt: DateTime(2026, 1, 2),
      correctCount: attempt.answers.where((a) => a.isCorrect).length,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A quiz repository serving [questions] as the quiz [title].
class QuestionQuizzes implements QuizRepository {
  QuestionQuizzes(this.questions, {this.title = 'Quiz'});

  final List<Question> questions;
  final String title;

  @override
  Future<Quiz> fetchQuiz(String quizId) async => Quiz(
    id: quizId,
    title: title,
    classCode: 'ITE13',
    questionCount: questions.length,
    difficulty: Difficulty.mixed,
  );

  @override
  Future<List<Question>> fetchQuestions(String quizId) async => questions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A comment repository serving [comments] (for any question), whose calls a
/// test can count, hold and fail:
/// - loading: [fetches], [filters] (the filter of each call), [fail], [gate]
///   (holds every load) and [filterGates] (holds the loads of one filter);
/// - posting: [posted] (the text of each call), [failPost], [postGate] and
///   [hidePosted];
/// - marking helpful: [marked] (the comment of each call), [failHelpful] and
///   [helpfulGate].
///
/// A gate holds a call until it completes, and fails it when it completes with
/// an error. A load answers with the list of the moment it was called, however
/// long a gate holds it, as a slow network would. A posted comment goes first,
/// as the fake's does, and a mark adds one to the count.
class QuestionComments implements CommentRepository {
  QuestionComments(List<Comment> comments) : comments = List.of(comments);

  List<Comment> comments;
  int fetches = 0;
  bool fail = false;
  final filters = <CommentFilter>[];

  /// While set, loading the comments waits for it.
  Completer<void>? gate;

  /// While a gate is set for a filter, loading that filter waits for it.
  final filterGates = <CommentFilter, Completer<void>>{};

  final posted = <String>[];
  bool failPost = false;
  Completer<void>? postGate;

  /// A posted comment is answered, but not listed (a backend that is slow to
  /// show it).
  bool hidePosted = false;

  final marked = <String>[];
  bool failHelpful = false;
  Completer<void>? helpfulGate;

  final reports = <(String, ReportReason)>[];

  @override
  Future<Comment> fetchComment(String commentId) async =>
      comments.firstWhere((c) => c.id == commentId);

  @override
  Future<void> reportComment(
    String commentId, {
    required ReportReason reason,
    String details = '',
  }) async => reports.add((commentId, reason));

  /// The comments [filter] lists, as the fake lists them.
  List<Comment> listFor(CommentFilter filter) => switch (filter) {
    CommentFilter.all => List.of(comments),
    CommentFilter.mostHelpful =>
      comments.where((c) => c.tags.contains(CommentTag.mostHelpful)).toList()
        ..sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount)),
    CommentFilter.fromCreator =>
      comments.where((c) => c.tags.contains(CommentTag.creator)).toList(),
  };

  @override
  Future<List<Comment>> fetchComments(
    String questionId, {
    CommentFilter filter = CommentFilter.all,
  }) async {
    fetches++;
    filters.add(filter);
    final answer = listFor(filter);
    await gate?.future;
    await filterGates[filter]?.future;
    if (fail) throw stubFailure;
    return answer;
  }

  @override
  Future<Comment> postComment(String questionId, String body) async {
    posted.add(body);
    await postGate?.future;
    if (failPost) throw stubFailure;
    final comment = Comment(
      id: 'posted-${posted.length}',
      questionId: questionId,
      authorId: 'me',
      authorName: 'Bryan Ramos',
      authorMeta: 'BSIT - II',
      postedAt: DateTime(2026, 11, 24, 19, 30),
      body: body,
    );
    if (!hidePosted) comments = [comment, ...comments];
    return comment;
  }

  @override
  Future<Comment> markHelpful(String commentId) async {
    marked.add(commentId);
    await helpfulGate?.future;
    if (failHelpful) throw stubFailure;
    final index = comments.indexWhere((c) => c.id == commentId);
    comments[index] = comments[index].copyWith(
      helpfulCount: comments[index].helpfulCount + 1,
    );
    return comments[index];
  }
}

/// A multiple-choice question whose right option is [correct].
Question multipleChoice(
  int n, {
  int correct = 1,
  String? category,
  String? explanation = 'Because it is.',
  String? sourceLabel,
}) => Question(
  id: 'q$n',
  prompt: 'Question text $n',
  category: category,
  options: const ['A', 'B', 'C', 'D'],
  correctIndex: correct,
  explanation: explanation,
  sourceLabel: sourceLabel,
);

/// An identification question answered by typing [answer] (GAP-16).
Question identification(int n, {String answer = 'Central Processing Unit'}) =>
    Question(
      id: 'q$n',
      prompt: 'Name it $n',
      type: QuestionType.identification,
      options: [answer],
      correctIndex: 0,
      explanation: 'It is $answer.',
    );

/// Sizes the view to [size] dp for the rest of the test: for the layout and for
/// `MediaQuery`, which `setSurfaceSize` alone leaves at the default size.
void useQuestionSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// Sets the system text scale for the rest of the test.
void setQuestionTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Opens the run on top of the signed-in app and returns the attempt
/// repository it plays on. [attempts] defaults to a fresh run on the sample
/// quiz; [questions] replace the sample quiz's questions ([quizTitle] is the
/// quiz they are in); [comments] replace the fake discussion. With [deepLink]
/// the run is the only page, as when opened from a link; with [navigate] false
/// the app stays on Home, for a test that opens the run itself.
Future<QuestionAttempts> openQuestion(
  WidgetTester tester, {
  QuestionAttempts? attempts,
  List<Question>? questions,
  String quizTitle = 'Quiz',
  CommentRepository? comments,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  bool deepLink = false,
  bool navigate = true,
  List<Override> overrides = const [],
}) async {
  final repository = attempts ?? QuestionAttempts(newAttempt());
  useQuestionSize(tester, size);
  setQuestionTextScale(tester, textScale);
  // Home sits under the run, and its own layout is not what these tests are
  // about: it overflows by 9 px at 428 x 926 with text x1.3. So overflow is
  // ignored while Home is built, and only the run's frames count.
  await _ignoringOverflow(
    () => pumpHome(
      tester,
      config: config,
      size: size,
      overrides: [
        attemptRepositoryProvider.overrideWithValue(repository),
        if (questions != null)
          quizRepositoryProvider.overrideWithValue(
            QuestionQuizzes(questions, title: quizTitle),
          ),
        if (comments != null)
          commentRepositoryProvider.overrideWithValue(comments),
        ...overrides,
      ],
    ),
  );
  if (deepLink) {
    router(tester).go(Routes.question(runId));
    await tester.pumpAndSettle();
  } else if (navigate) {
    unawaited(router(tester).push(Routes.question(runId)));
    await tester.pumpAndSettle();
  }
  return repository;
}

/// Runs [body] with layout overflow errors ignored (and every other error
/// reported as usual).
Future<void> _ignoringOverflow(Future<void> Function() body) async {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    original?.call(details);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = original;
  }
}

/// The option whose text is [label].
Finder option(String label) =>
    find.byWidgetPredicate((w) => w is AppAnswerOption && w.label == label);

/// The state the option [label] is drawn in.
AppAnswerOptionState optionState(WidgetTester tester, String label) =>
    tester.widget<AppAnswerOption>(option(label)).state;

/// The button labelled [label].
Finder button(String label) => find.widgetWithText(AppButton, label);

/// Whether the button [label] can be pressed.
bool isEnabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(button(label)).onPressed != null;

/// Taps [finder], bringing it on screen first, and lets the screen settle.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Picks the option [label] and presses "Check answer".
Future<void> answer(WidgetTester tester, String label) async {
  await tapAndSettle(tester, option(label));
  await tapAndSettle(tester, button('Check answer'));
}

/// Opens the real fakes' run [id] (no attempt double): the signed-in app with
/// the sample data, on top of Home.
Future<void> pumpAnyRun(WidgetTester tester, String id) async {
  useQuestionSize(tester, const Size(428, 926));
  await pumpHome(tester, location: Routes.question(id));
}

/// The design's question (124-126): "Which part of the computer ...", with
/// "Central Processing Unit" the right option (index 1).
const designQuestion = Question(
  id: 'intro-computing-q1',
  prompt: 'Which part of the computer carries out instructions from programs?',
  options: ['Monitor', 'Central Processing Unit', 'Hard drive', 'Keyboard'],
  correctIndex: 1,
  explanation:
      'The CPU executes program instructions and performs calculations and '
      'control operations.',
  sourceLabel: 'Week 1 · Computer Basics',
);

/// A run of [questions] (the design's question by default) in the state the
/// controller would have put it in, for the widgets that take a [QuizRun].
QuizRun runOf({
  List<Question>? questions,
  int index = 0,
  QuizRunPhase phase = QuizRunPhase.answering,
  int? selected,
  String typed = '',
  int tries = 0,
  bool saving = false,
  bool saveFailed = false,
  GameSettings settings = const GameSettings(),
  GameMode mode = GameMode.reviewerQuest,
  AttemptKind kind = AttemptKind.game,
  int hearts = Attempt.maxHearts,
}) {
  final list = questions ?? const [designQuestion];
  return QuizRun(
    attempt: newAttempt(
      kind: kind,
      mode: mode,
      settings: settings,
      hearts: hearts,
      total: list.length,
    ),
    quiz: Quiz(
      id: 'intro-computing',
      title: 'Intro to Computing Quiz',
      classCode: 'ITE13',
      questionCount: list.length,
      difficulty: Difficulty.mixed,
    ),
    questions: list,
    askBeforeReveal: settings.askBeforeReveal,
    index: index,
    selected: selected,
    typed: typed,
    phase: phase,
    tries: tries,
    saving: saving,
    saveFailed: saveFailed,
  );
}

/// Pumps [child] at the top left of a [width]-wide box on the app theme, with
/// the system text scale at [textScale] and [bottomInset] of safe area (the
/// design's home indicator is 24), for tests of one widget. [scrollable]
/// puts it in a scroll view, as the screen does.
Future<void> pumpQuestionWidget(
  WidgetTester tester,
  Widget child, {
  double width = 394,
  double textScale = 1,
  double bottomInset = 0,
  bool scrollable = false,
  List<Override> overrides = const [],
}) {
  final box = SizedBox(width: width, child: child);
  return tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            padding: EdgeInsets.only(bottom: bottomInset),
            viewPadding: EdgeInsets.only(bottom: bottomInset),
          ),
          child: app!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: scrollable ? SingleChildScrollView(child: box) : box,
          ),
        ),
      ),
    ),
  );
}

/// A comment on any question, posted an hour before the design's "now".
Comment commentOf(int n, {Set<CommentTag> tags = const {}}) => Comment(
  id: 'c$n',
  questionId: 'q',
  authorId: 'u$n',
  authorName: 'Student $n',
  authorMeta: 'BSIT - II',
  postedAt: DateTime(2026, 11, 24, 18, 30),
  body: 'Comment $n.',
  helpfulCount: n,
  tags: tags,
);
