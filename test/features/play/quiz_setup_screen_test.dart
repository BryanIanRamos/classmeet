import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/quiz_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/quiz_formats.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/streak_run_screen.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_mode_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

const _tall = Size(428, 1500);
final _setup = Routes.quizSetup('intro-computing');

typedef _Start = ({
  String quizId,
  GameMode mode,
  GameSettings settings,
  QuizFormat? format,
  int? total,
});

class _Attempts implements AttemptRepository {
  final starts = <_Start>[];
  bool fail = false;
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
    starts.add((
      quizId: quizId,
      mode: mode,
      settings: settings,
      format: format,
      total: total,
    ));
    await gate?.future;
    if (fail) throw const RepositoryException('start');
    return Attempt(
      id: 'attempt-9',
      quizId: quizId,
      mode: mode,
      settings: settings,
      startedAt: DateTime(2026),
    );
  }

  @override
  Future<Attempt> fetchAttempt(String attemptId) async =>
      throw const RepositoryException('not here');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The sample quiz with only its true or false statements: nothing to ask
/// as multiple choice or identification.
class _StatementsOnly extends FakeQuizRepository {
  _StatementsOnly() : super(FakeConfig.instant);

  @override
  Future<List<Question>> fetchQuestions(String quizId) async => [
    for (final q in await super.fetchQuestions(quizId))
      if (q.type == QuestionType.trueOrFalse) q,
  ];
}

Future<_Attempts> _open(
  WidgetTester tester, {
  String? location,
  Size size = _tall,
  QuizRepository? quizzes,
}) async {
  final attempts = _Attempts();
  await pumpHome(
    tester,
    location: location ?? _setup,
    size: size,
    overrides: <Override>[
      attemptRepositoryProvider.overrideWithValue(attempts),
      streakRunClockProvider.overrideWithValue(false),
      summitClimbClockProvider.overrideWithValue(false),
      if (quizzes != null) quizRepositoryProvider.overrideWithValue(quizzes),
    ],
  );
  return attempts;
}

/// The question type chosen on the setup (D-37).
Iterable<QuizFormat> _formats(WidgetTester tester) => [
  for (final format in QuizFormat.values)
    if (tester
        .widget<AppChip>(find.byKey(QuizSetupScreen.formatKey(format)))
        .selected)
      format,
];

Iterable<GameMode> _selected(WidgetTester tester) => tester
    .widgetList<QuizModeRow>(find.byType(QuizModeRow))
    .where((r) => r.selected)
    .map((r) => r.mode);

void main() {
  group('QuizSetupScreen (123)', () {
    testWidgets('shows the quiz, the modes and the settings', (tester) async {
      await _open(tester);
      expect(find.text('Intro to Computing Quiz'), findsNWidgets(2));
      expect(find.text('ITE13 · 20 items · Mixed difficulty'), findsOneWidget);
      expect(find.text('Multiple choice'), findsOneWidget);
      expect(find.text('Identification'), findsOneWidget);
      for (final mode in GameMode.values) {
        expect(find.text(mode.label), findsOneWidget);
        expect(find.text(mode.longCaption), findsOneWidget);
      }
      // The modes in the hub's groups (D-37), each under its label.
      for (final group in GameGroup.values) {
        final label = tester.getRect(
          find.byKey(QuizSetupScreen.groupKey(group)),
        );
        expect(find.text(group.label), findsOneWidget);
        for (final mode in group.modes) {
          expect(
            tester.getTopLeft(find.byKey(ValueKey('mode-${mode.name}'))).dy,
            greaterThan(label.bottom),
            reason: mode.name,
          );
        }
      }
      double top(GameMode mode) =>
          tester.getTopLeft(find.byKey(ValueKey('mode-${mode.name}'))).dy;
      expect(
        [
          GameMode.standard,
          GameMode.bossFight,
          GameMode.reviewerQuest,
          GameMode.streakRun,
          GameMode.quizBattle,
          GameMode.semesterRush,
        ].map(top).toList(),
        orderedEquals(
          [
            GameMode.standard,
            GameMode.bossFight,
            GameMode.reviewerQuest,
            GameMode.streakRun,
            GameMode.quizBattle,
            GameMode.semesterRush,
          ].map(top).toList()..sort(),
        ),
      );
      expect(_selected(tester), [GameMode.standard]);
      for (final copy in [
        'Game mode',
        'Choose how you want to play',
        'Game settings',
        'Ask before revealing answers',
        'Try again before seeing the solution',
        'Student comments',
        'Show class discussion after answering',
        'Timed practice',
        'Add a timer to each question',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(
        tester
            .widgetList<AppToggle>(find.byType(AppToggle))
            .map((t) => t.value),
        [true, true, false],
      );
    });

    testWidgets('the chapters note belongs to Reviewer Quest', (tester) async {
      await _open(tester);
      expect(find.text(QuizSetupScreen.questNote), findsNothing);
      await tester.tap(find.text('Reviewer Quest'));
      await tester.pumpAndSettle();
      expect(_selected(tester), [GameMode.reviewerQuest]);
      expect(find.text(QuizSetupScreen.questNote), findsOneWidget);
    });

    testWidgets('a mode in the route is chosen first', (tester) async {
      await _open(
        tester,
        location: Routes.quizSetup('intro-computing', mode: 'streakRun'),
      );
      expect(_selected(tester), [GameMode.streakRun]);
    });

    testWidgets('an unknown mode in the route is Standard', (tester) async {
      await _open(
        tester,
        location: Routes.quizSetup('intro-computing', mode: 'nope'),
      );
      expect(_selected(tester), [GameMode.standard]);
    });

    group('question type (D-37)', () {
      int count(QuizFormat format) =>
          QuizFormats.countOf(sampleIntroComputingQuestions, format);

      testWidgets('Standard shows each type with its count, All first', (
        tester,
      ) async {
        await _open(tester);
        expect(find.text(QuizSetupScreen.formatHeading), findsOneWidget);
        for (final format in QuizFormat.values) {
          expect(
            find.text(QuizSetupScreen.formatLabelOf(format, count(format))),
            findsOneWidget,
            reason: format.name,
          );
        }
        expect(find.text('Multiple choice · 15'), findsOneWidget);
        expect(find.text('All (shuffled) · 20'), findsOneWidget);
        expect(_formats(tester), [QuizFormat.all]);
      });

      testWidgets('a type in the route is chosen first', (tester) async {
        await _open(
          tester,
          location: Routes.quizSetup(
            'intro-computing',
            format: QuizFormat.identification.name,
          ),
        );
        expect(_formats(tester), [QuizFormat.identification]);
      });

      testWidgets('the types belong to Standard', (tester) async {
        await _open(tester);
        await tester.tap(find.text('Reviewer Quest'));
        await tester.pumpAndSettle();
        expect(find.text(QuizSetupScreen.formatHeading), findsNothing);
        expect(
          find.byKey(QuizSetupScreen.formatKey(QuizFormat.all)),
          findsNothing,
        );
      });

      testWidgets('the chosen type starts the run with its count', (
        tester,
      ) async {
        final attempts = await _open(tester);
        await tester.tap(
          find.byKey(QuizSetupScreen.formatKey(QuizFormat.trueOrFalse)),
        );
        await tester.pumpAndSettle();
        expect(_formats(tester), [QuizFormat.trueOrFalse]);
        await tester.tap(find.text('Start playing'));
        await tester.pumpAndSettle();
        final start = attempts.starts.single;
        expect(start.mode, GameMode.standard);
        expect(start.format, QuizFormat.trueOrFalse);
        expect(start.total, count(QuizFormat.trueOrFalse));
        expect(location(tester), Routes.question('attempt-9'));
      });

      testWidgets('another mode starts with no type', (tester) async {
        final attempts = await _open(tester);
        await tester.tap(find.text('Reviewer Quest'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start playing'));
        await tester.pumpAndSettle();
        expect(attempts.starts.single.format, isNull);
        expect(attempts.starts.single.total, isNull);
      });

      testWidgets('a type the quiz cannot ask is greyed out', (tester) async {
        await _open(tester, quizzes: _StatementsOnly());
        AppChip chip(QuizFormat format) => tester.widget<AppChip>(
          find.byKey(QuizSetupScreen.formatKey(format)),
        );
        expect(chip(QuizFormat.trueOrFalse).enabled, isTrue);
        expect(chip(QuizFormat.all).enabled, isTrue);
        expect(chip(QuizFormat.multipleChoice).enabled, isFalse);
        expect(chip(QuizFormat.identification).enabled, isFalse);
        expect(find.text('Multiple choice · 0'), findsOneWidget);
        await tester.tap(
          find.byKey(QuizSetupScreen.formatKey(QuizFormat.multipleChoice)),
        );
        await tester.pumpAndSettle();
        expect(_formats(tester), [QuizFormat.all]);
      });
    });

    group('Boss Fight level (D-37)', () {
      Future<void> chooseBossFight(WidgetTester tester) async {
        await tester.tap(find.text('Boss Fight'));
        await tester.pumpAndSettle();
      }

      testWidgets('Easy, Normal and Hard, with the enemies\' hearts', (
        tester,
      ) async {
        await _open(tester);
        expect(find.text(QuizSetupScreen.bossLevelHeading), findsNothing);
        await chooseBossFight(tester);
        expect(find.text(QuizSetupScreen.bossLevelHeading), findsOneWidget);
        AppChip chip(BossFightLevel level) => tester.widget<AppChip>(
          find.byKey(QuizSetupScreen.bossLevelKey(level)),
        );
        expect(chip(BossFightLevel.normal).selected, isTrue);
        // The sample quiz's 20 questions: 20 hearts at Normal.
        expect(find.text('Enemies have 20 hearts in all'), findsOneWidget);
        await tester.tap(
          find.byKey(QuizSetupScreen.bossLevelKey(BossFightLevel.hard)),
        );
        await tester.pumpAndSettle();
        expect(chip(BossFightLevel.hard).selected, isTrue);
        expect(find.text('Enemies have 30 hearts in all'), findsOneWidget);
        await tester.tap(
          find.byKey(QuizSetupScreen.bossLevelKey(BossFightLevel.easy)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Enemies have 12 hearts in all'), findsOneWidget);
      });

      testWidgets('Hard opens the fight at its level', (tester) async {
        await _open(tester);
        await chooseBossFight(tester);
        await tester.tap(
          find.byKey(QuizSetupScreen.bossLevelKey(BossFightLevel.hard)),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start playing'));
        await tester.pumpAndSettle();
        expect(
          location(tester),
          Routes.bossFight('intro-computing', level: 'hard'),
        );
        expect(
          tester.widget<BossFightScreen>(find.byType(BossFightScreen)).level,
          BossFightLevel.hard,
        );
      });
    });

    testWidgets('Start playing starts the run with the choices', (
      tester,
    ) async {
      final attempts = await _open(tester);
      await tester.tap(find.text('Reviewer Quest'));
      // Standard's question types leave, so the toggles move up.
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppToggle).at(0));
      await tester.tap(find.byType(AppToggle).at(1));
      await tester.tap(find.byType(AppToggle).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      final start = attempts.starts.single;
      expect(start.quizId, 'intro-computing');
      expect(start.mode, GameMode.reviewerQuest);
      expect(start.settings.askBeforeReveal, isFalse);
      expect(start.settings.showComments, isFalse);
      expect(start.settings.timed, isTrue);
      expect(location(tester), Routes.question('attempt-9'));
      expect(find.byType(QuestionScreen), findsOneWidget);
      // The setup was replaced.
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Streak Run races friends in a room by default (D-37)', (
      tester,
    ) async {
      final attempts = await _open(tester);
      await tester.tap(find.text('Streak Run'));
      await tester.pumpAndSettle();
      expect(find.text(QuizSetupScreen.streakRaceNote), findsOneWidget);
      final create = find.text(QuizSetupScreen.createRoomLabel);
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(find.byType(RushRoomScreen), findsOneWidget);
      expect(find.text('Streak Run race room'), findsOneWidget);
      expect(find.text('Streak Run race · up to 6 players'), findsOneWidget);
    });

    testWidgets('a solo Streak Run opens the run itself, with no attempt', (
      tester,
    ) async {
      final attempts = await _open(tester);
      await tester.tap(find.text('Streak Run'));
      await tester.pumpAndSettle();
      final solo = find.byKey(QuizSetupScreen.streakOnlineKey(online: false));
      await tester.ensureVisible(solo);
      await tester.pumpAndSettle();
      await tester.tap(solo);
      await tester.pumpAndSettle();
      expect(find.text(QuizSetupScreen.streakSoloNote), findsOneWidget);
      await tester.ensureVisible(find.text('Start playing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(location(tester), Routes.streakRun('intro-computing'));
      expect(find.byType(StreakRunScreen), findsOneWidget);
    });

    testWidgets('Boss Fight opens the fight itself, with no attempt', (
      tester,
    ) async {
      final attempts = await _open(tester);
      final row = find.byKey(const ValueKey('mode-bossFight'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(_selected(tester), [GameMode.bossFight]);
      expect(find.text(QuizSetupScreen.bossNote), findsOneWidget);
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(location(tester), Routes.bossFight('intro-computing'));
      expect(find.byType(BossFightScreen), findsOneWidget);
    });

    testWidgets('Summit Climb opens a room for a rope of 3 by default '
        '(D-52)', (tester) async {
      final attempts = await _open(
        tester,
        location: Routes.quizSetup('intro-computing', mode: 'summitClimb'),
      );
      expect(_selected(tester), [GameMode.summitClimb]);
      expect(find.text(QuizSetupScreen.summitRoomNote), findsOneWidget);
      final create = find.text(QuizSetupScreen.createRoomLabel);
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(find.byType(RushRoomScreen), findsOneWidget);
      expect(find.text('Summit Climb · a rope of 3'), findsOneWidget);
    });

    testWidgets('Summit Climb with computer classmates opens the climb '
        'itself, with no room', (tester) async {
      final attempts = await _open(
        tester,
        location: Routes.quizSetup('intro-computing', mode: 'summitClimb'),
      );
      expect(_selected(tester), [GameMode.summitClimb]);
      final practice = find.byKey(
        QuizSetupScreen.summitOnlineKey(online: false),
      );
      await tester.ensureVisible(practice);
      await tester.pumpAndSettle();
      await tester.tap(practice);
      await tester.pumpAndSettle();
      expect(find.text(QuizSetupScreen.summitPracticeNote), findsOneWidget);
      await tester.ensureVisible(find.text('Start playing'));
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(location(tester), Routes.summitClimb('intro-computing'));
      expect(find.byType(SummitClimbScreen), findsOneWidget);
    });

    testWidgets('a double tap starts one run', (tester) async {
      final attempts = await _open(tester);
      attempts.gate = Completer<void>();
      await tester.tap(find.text('Start playing'));
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Start playing'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Start playing'), warnIfMissed: false);
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(attempts.starts, hasLength(1));
    });

    testWidgets('a failed start can be tried again', (tester) async {
      final attempts = await _open(tester);
      attempts.fail = true;
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      attempts.fail = false;
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.question('attempt-9'));
    });

    testWidgets('leaving while it starts opens nothing', (tester) async {
      final attempts = await _open(tester);
      attempts.gate = Completer<void>();
      await tester.tap(find.text('Start playing'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Quiz Battle opens a one-on-one room (D-37)', (tester) async {
      final attempts = await _open(tester);
      await tester.tap(find.text('Quiz Battle'));
      await tester.pumpAndSettle();
      expect(find.text(QuizSetupScreen.battleNote), findsOneWidget);
      expect(find.text('Start playing'), findsNothing);
      final create = find.text(QuizSetupScreen.createRoomLabel);
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(attempts.starts, isEmpty);
      expect(find.byType(ComingSoonScreen), findsNothing);
      expect(find.text('Quiz Battle room'), findsOneWidget);
      expect(find.text('Players (1 of 2)'), findsOneWidget);
    });

    testWidgets('an unknown quiz shows an error state', (tester) async {
      await _open(tester, location: Routes.quizSetup('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Start playing'), findsNothing);
    });

    testWidgets('a mode row is a radio for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('mode-streakRun'))),
        isSemantics(
          label: 'Streak Run, Race friends or run solo',
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    for (final size in const [Size(360, 640), Size(428, 926)]) {
      testWidgets('no overflow at $size', (tester) async {
        await _open(tester, size: size);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
