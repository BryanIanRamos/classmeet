/// Shared helpers for the Mistake Bank (127) tests: a mistake repository whose
/// calls can be counted, held and failed, a harness for the controller, a
/// function that opens the screen on top of the signed-in app, and a small
/// router for the screen as the only page.
library;

import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/mistake_samples.dart';
import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/mistake_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/mistake_bank_controller.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../home/home_test_helpers.dart';

export '../home/home_test_helpers.dart'
    show container, emptyConfig, errorConfig, location, router;

/// The smallest phone the app supports and the design's phone.
const bankSizes = [Size(360, 640), Size(428, 926)];

/// A phone tall enough to build every row of the sample bank (38 rows of 64
/// with 16 between them), so a test can count and order the whole list.
const bankTall = Size(428, 4000);

/// The system font size the layouts are also checked at.
const largeText = 1.3;

/// What the stub throws when a call is made to fail.
const stubFailure = RepositoryException('stub failure');

/// The classes of the sample bank, in the order they first appear.
const sampleClassCodes = ['ITE13', 'CSC126', 'IS109'];

/// The first five questions of the sample bank, which are the design's rows:
/// the prompt and the line under it. (The design's fourth row says "Calculus"
/// where the chips say IS109: the sample uses IS109, INC-32.)
const designRows = [
  ('What does RAM stand for?', 'ITE13 · Missed 3 times'),
  ('List four functions of a computer', 'ITE13 · Missed 2 times'),
  ('Explain the if–else syntax in C', 'CSC126 · Missed 2 times'),
  ('Evaluate the limit of sin(x)/x', 'IS109 · Missed 1 time'),
  ('Convert binary 1011 to decimal', 'ITE13 · Missed 1 time'),
];

/// A mistake entry that is waiting to be mastered.
MistakeEntry due(
  String id,
  String prompt,
  String classCode, {
  int missed = 1,
}) => MistakeEntry(
  questionId: id,
  prompt: prompt,
  classCode: classCode,
  missCount: missed,
);

/// A mistake entry that is mastered.
MistakeEntry mastered(String id, String prompt, String classCode) =>
    MistakeEntry(
      questionId: id,
      prompt: prompt,
      classCode: classCode,
      correctStreak: MistakeEntry.masteryStreak,
    );

/// The mistake bank (the sample one: 38 questions, 12 mastered, unless given
/// [entries]), whose calls a test can count, hold and fail.
///
/// Each `before…` hook runs before its call is answered: a hook that waits for
/// a `Completer` holds the call, one that throws fails it (completing a gate
/// with `completeError` does both at once). The call number counts from 1. A
/// list answers with the entries of the moment it was called, however long its
/// hook holds it, as a slow network would. The order is the fake's: the
/// questions still to master first, then the mastered ones.
class StubMistakes implements MistakeRepository {
  StubMistakes({List<MistakeEntry>? entries})
    : entries = List.of(entries ?? sampleMistakes);

  /// The bank; a test may change it between calls.
  final List<MistakeEntry> entries;

  Future<void> Function(int call)? beforeFetchSummary;
  Future<void> Function(int call, String? classCode)? beforeFetchMistakes;

  /// The class code each `fetchMistakes` call was given, in call order.
  final listCalls = <String?>[];

  int summaryCalls = 0;

  @override
  Future<MistakeBankSummary> fetchSummary() async {
    final call = ++summaryCalls;
    final summary = MistakeBankSummary(
      total: entries.length,
      mastered: entries.where((e) => e.isMastered).length,
    );
    await beforeFetchSummary?.call(call);
    return summary;
  }

  @override
  Future<MistakeDetail> fetchMistake(String questionId) async => MistakeDetail(
    entry: entries.firstWhere((e) => e.questionId == questionId),
  );

  @override
  Future<List<MistakeEntry>> fetchMistakes({String? classCode}) async {
    listCalls.add(classCode);
    final call = listCalls.length;
    final list = entries
        .where((e) => classCode == null || e.classCode == classCode)
        .toList();
    final answer = [
      ...list.where((e) => !e.isMastered),
      ...list.where((e) => e.isMastered),
    ];
    await beforeFetchMistakes?.call(call, classCode);
    return answer;
  }

  @override
  Future<MistakeEntry> recordPractice(
    String questionId, {
    required bool correct,
  }) async => throw UnsupportedError('Practice is not designed (127)');

  /// What games banked (D-46), for tests.
  final banked = <({String classCode, List<Question> questions})>[];

  @override
  Future<void> recordMisses({
    required String classCode,
    required List<Question> questions,
  }) async => banked.add((classCode: classCode, questions: questions));
}

/// A hook that fails the list calls whose numbers are in [calls] and lets the
/// others through.
Future<void> Function(int call, String? classCode) failListCalls(
  Set<int> calls,
) => (call, _) async {
  if (calls.contains(call)) throw stubFailure;
};

/// A hook that holds each list call that has a gate (by call number) until
/// the gate completes, or fails the call when it completes with an error. The
/// other calls go straight through.
Future<void> Function(int call, String? classCode) holdListCalls(
  Map<int, Completer<void>> gates,
) =>
    (call, _) => gates[call]?.future ?? Future<void>.value();

/// A container with [mistakeBankControllerProvider] listened to (it is
/// auto-disposed), the way the screen holds it.
class MistakeBankControllerHarness {
  MistakeBankControllerHarness._(this.container, this.subscription);

  /// Opens the controller and lets the first load finish. To look at the page
  /// while it loads, hold a call of [mistakes] (the stub answers within the
  /// same turn of the event loop otherwise).
  static Future<MistakeBankControllerHarness> open({
    StubMistakes? mistakes,
    FakeConfig config = FakeConfig.instant,
  }) async {
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        if (mistakes != null)
          mistakeRepositoryProvider.overrideWithValue(mistakes),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      mistakeBankControllerProvider,
      (_, _) {},
    );
    final harness = MistakeBankControllerHarness._(container, subscription);
    await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final ProviderSubscription<AsyncValue<MistakeBankData>> subscription;

  MistakeBankController get controller =>
      container.read(mistakeBankControllerProvider.notifier);

  AsyncValue<MistakeBankData> get state => subscription.read();

  /// What the page shows; fails the test while it is loading or has failed.
  MistakeBankData get data => state.requireValue;

  /// The controller is alive (it is auto-disposed once nothing listens).
  bool get exists => container.read(mistakeBankControllerProvider.exists);

  /// Stops listening, as leaving the screen does.
  void leave() => subscription.close();
}

/// Sets the system text scale for the rest of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Sizes the view to [size] dp for the rest of the test: for layout and for
/// `MediaQuery` (`setSurfaceSize` alone leaves the `MediaQuery` size at the
/// default).
void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// Opens the signed-in app on Home and the Mistake Bank over it, with the
/// fake data of [config] (the sample bank by default). Pass [mistakes] to
/// serve the bank from a [StubMistakes] instead.
Future<void> openBank(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  StubMistakes? mistakes,
  Size size = const Size(428, 926),
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.mistakeBank,
    overrides: [
      if (mistakes != null)
        mistakeRepositoryProvider.overrideWithValue(mistakes),
      ...overrides,
    ],
  );
}

/// Opens the signed-in app on Home, without waiting for the Mistake Bank, so a
/// test can look at it while it loads: the loader never lets a settle end.
Future<void> openBankLoading(
  WidgetTester tester, {
  required StubMistakes mistakes,
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await pumpHome(
    tester,
    size: size,
    overrides: [mistakeRepositoryProvider.overrideWithValue(mistakes)],
  );
  unawaited(router(tester).push(Routes.mistakeBank));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// The bank in a small router of its own, without the rest of the app (no
/// Home under it, so a layout test sees this screen only), with the pages Back
/// leads to: a start page (text "start") and the Play tab (text "play").
///
/// With [deepLink] the bank is the first and only page, so Back has nothing
/// to pop and goes to `/play`. Without it the bank is pushed over the start
/// page, and Back pops to it. Serve the bank from [mistakes] or the fake data
/// of [config]. [settle] false stops after a few frames, to look at a loader.
Future<GoRouter> openBankInRouter(
  WidgetTester tester, {
  bool deepLink = false,
  Size size = const Size(428, 926),
  double textScale = 1,
  FakeConfig config = FakeConfig.instant,
  StubMistakes? mistakes,
  bool settle = true,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? Routes.mistakeBank : '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('start')),
      ),
      GoRoute(
        path: Routes.play,
        builder: (_, _) => const Scaffold(body: Text('play')),
      ),
      GoRoute(
        path: Routes.mistakeBank,
        builder: (_, _) => const MistakeBankScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        if (mistakes != null)
          mistakeRepositoryProvider.overrideWithValue(mistakes),
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  if (!deepLink) {
    await tester.pumpAndSettle();
    unawaited(router.push(Routes.mistakeBank));
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return router;
}
