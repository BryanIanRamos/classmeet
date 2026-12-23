import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_climb_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show useSize;

/// Summit Climb (D-49): the climb, slips and pulls, asking the team, the
/// rope clue, a camp's gear vote, the results, leaving, and the empty and
/// error scenarios.

const _quiz = 'intro-computing';
final _route = Routes.summitClimb(_quiz);
final _provider = summitClimbControllerProvider(_quiz);

/// Classmates who always miss and never slip (unless a test says), a deck
/// in order and Tent votes.
final class _Dice implements SummitDice {
  bool Function(double p) roll = (_) => false;

  @override
  bool chance(double p) => roll(p);

  @override
  int below(int n) => n - 1;
}

late _Dice _dice;

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  bool playIntros = false,
}) async {
  _dice = _Dice();
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: _route,
    size: size,
    playIntros: playIntros,
    overrides: [
      summitClimbClockProvider.overrideWithValue(false),
      summitDiceProvider.overrideWithValue(_dice),
    ],
  );
}

SummitClimbState _climb(WidgetTester tester) =>
    container(tester).read(_provider).requireValue;

SummitClimbController _ctl(WidgetTester tester) =>
    container(tester).read(_provider.notifier);

/// Taps the right answer, or a wrong one, and waits for the next question.
Future<void> _answer(WidgetTester tester, {required bool right}) async {
  final s = _climb(tester);
  final q = s.question;
  final wrong = [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.correctIndex && !s.hidden.contains(i)) i,
  ].first;
  final option = find.text(q.options[right ? q.correctIndex : wrong]);
  await tester.ensureVisible(option);
  await tester.tap(option);
  await tester.pump();
  await tester.pump(SummitClimbScreen.feedbackDelay);
  await _run(tester);
}

/// Lets [ms] of animation run in frames. A slipped owl keeps swaying, so
/// the page never settles while someone hangs on the rope.
Future<void> _run(WidgetTester tester, [int ms = 800]) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f);
  await tester.tap(f);
  await _run(tester);
}

/// The [Semantics] widget with [label].
Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  testWidgets('opens on the first question at Base', (tester) async {
    await _open(tester);
    final q = sampleIntroComputingQuestions.first;
    expect(find.text(SummitClimbScreen.title), findsOneWidget);
    expect(find.text('Leg 1 of 4 · Base → Camp 1'), findsOneWidget);
    expect(find.text(q.prompt), findsOneWidget);
    for (final option in q.options) {
      expect(find.text(option), findsOneWidget);
    }
    expect(find.text('Question 1 · Switchback 1 of 3'), findsOneWidget);
    expect(find.text('Storm · 6 questions behind'), findsOneWidget);
    expect(_label('${SummitRopeMeter.label}, 6 of 6'), findsOneWidget);
    expect(_label('Mika, Thinking…'), findsOneWidget);
    expect(_label('You, Your turn'), findsOneWidget);
    expect(find.text(SummitClimbScreen.askLabel), findsOneWidget);
  });

  testWidgets('a right answer climbs; the next is a rope clue', (tester) async {
    await _open(tester);
    await _answer(tester, right: true);
    expect(_climb(tester).step, 1);
    expect(find.text(SummitClimbScreen.clueTitle), findsOneWidget);
    expect(find.text('Your piece'), findsOneWidget);
    expect(find.text('Mika shared'), findsOneWidget);
    expect(find.text('Jun is sharing…'), findsOneWidget);
    final s = _climb(tester);
    final (_, mine) = s.clues.first;
    expect(
      find.text(SummitClimbScreen.clueOf(s.question.options[mine])),
      findsOneWidget,
    );
    for (var i = 0; i < SummitClimbRules.lateClueSeconds; i++) {
      _ctl(tester).tick();
    }
    await _run(tester);
    expect(find.text('Jun shared'), findsOneWidget);
  });

  testWidgets('a slip asks a quick pull; missing it frays the rope', (
    tester,
  ) async {
    await _open(tester);
    await _answer(tester, right: false);
    expect(find.text('You slipped! Pull yourself up'), findsOneWidget);
    expect(_label('You, Slipped!'), findsOneWidget);
    expect(find.textContaining('Quick pull'), findsOneWidget);
    await _answer(tester, right: false);
    expect(
      find.text('The team hauled you up, but the rope frayed.'),
      findsOneWidget,
    );
    expect(_label('${SummitRopeMeter.label}, 5 of 6'), findsOneWidget);
  });

  testWidgets('a classmate slips and you pull them up', (tester) async {
    await _open(tester);
    _dice.roll = (p) =>
        p == SummitMate.mika.accuracy || p == SummitClimbRules.mateSlipChance;
    await _answer(tester, right: true);
    expect(find.text('Jun slipped! Pull them up'), findsOneWidget);
    expect(
      find.text('Mika is pulling too. One right answer is enough.'),
      findsOneWidget,
    );
    await _answer(tester, right: true);
    expect(find.text('You pulled Jun up!'), findsOneWidget);
    // The cheer passes.
    await tester.pump(SummitClimbScreen.cheerTime);
    await _run(tester);
  });

  testWidgets('asking the team shows a suggestion, once a leg', (tester) async {
    await _open(tester);
    _dice.roll = (p) => p == SummitMate.mika.accuracy;
    await _tapText(tester, SummitClimbScreen.askLabel);
    final s = _climb(tester);
    expect(find.text(SummitClimbScreen.suggestionOf(s)), findsOneWidget);
    expect(find.text("Mika's first call on this climb"), findsOneWidget);
    expect(find.text(SummitClimbScreen.askedOf(s)), findsOneWidget);
    expect(find.text('Asked the team · next call at Camp 1'), findsOneWidget);
  });

  testWidgets('a camp votes for gear, then climbs on', (tester) async {
    await _open(tester);
    for (var i = 0; i < 3; i++) {
      await _answer(tester, right: true);
    }
    expect(find.text('Camp 1 reached!'), findsOneWidget);
    expect(find.text('Camp 1 · rest before Leg 2'), findsOneWidget);
    expect(_label('Mika, Votes Tent'), findsOneWidget);
    expect(_label('You, Deciding vote'), findsOneWidget);
    await tester.ensureVisible(find.text(SummitClimbScreen.voteLabel).first);
    await tester.tap(find.text(SummitClimbScreen.voteLabel).first);
    await _run(tester);
    expect(find.text(SummitClimbScreen.gearTitleOf(SummitGear.tent)), findsOne);
    await _tapText(tester, SummitClimbScreen.climbOnLabel);
    expect(find.text('Leg 2 of 4 · Camp 1 → Camp 2'), findsOneWidget);
    expect(_climb(tester).phase, SummitPhase.question);
  });

  testWidgets('the summit shows the team, the points and the misses', (
    tester,
  ) async {
    await _open(tester);
    await _answer(tester, right: false);
    await _answer(tester, right: true);
    var guard = 0;
    while (!_climb(tester).finished && guard++ < 40) {
      if (_climb(tester).phase == SummitPhase.camp) {
        _ctl(tester)
          ..vote(SummitGear.tent)
          ..leaveCamp();
        await _run(tester);
      } else {
        await _answer(tester, right: true);
      }
    }
    await _run(tester);
    expect(find.text(SummitClimbScreen.summitTitle), findsOneWidget);
    expect(find.text('Summit'), findsWidgets);
    expect(find.text('+100 study points'), findsOneWidget);
    expect(
      find.text('4 legs · 14 questions · nobody left behind'),
      findsOneWidget,
    );
    expect(find.text('13 of 14 right'), findsOneWidget);
    expect(find.text('Missed (1)'), findsOneWidget);
    await _tapText(tester, SummitClimbScreen.backLabel);
    expect(location(tester), Routes.home);
  });

  testWidgets('the storm ends a climb that keeps slipping', (tester) async {
    await _open(tester);
    var guard = 0;
    while (!_climb(tester).finished && guard++ < 20) {
      await _answer(tester, right: false);
    }
    expect(find.text(SummitClimbScreen.stormedTitle), findsOneWidget);
    expect(find.text('Reached Base'), findsOneWidget);
    await _tapText(tester, SummitClimbScreen.climbAgainLabel);
    expect(_climb(tester).step, 0);
    expect(find.text('Leg 1 of 4 · Base → Camp 1'), findsOneWidget);
  });

  testWidgets('closing asks first; leaving goes back', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip(SummitClimbScreen.closeLabel));
    await _run(tester);
    expect(find.text(SummitClimbScreen.leaveTitle), findsOneWidget);
    await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
    await _run(tester);
    expect(location(tester), Routes.home);
  });

  testWidgets('the guide shows on the first climb and from the ?', (
    tester,
  ) async {
    await _open(tester, playIntros: true);
    expect(find.byType(GameGuideView), findsOneWidget);
    await tester.tap(find.byKey(GameGuideView.skipKey));
    await _run(tester);
    expect(find.byType(GameGuideView), findsNothing);
    await tester.tap(find.byTooltip(SummitClimbScreen.guideLabel));
    await _run(tester);
    expect(find.byType(GameGuideView), findsOneWidget);
  });

  testWidgets('the empty scenario has nothing to climb', (tester) async {
    await _open(tester, config: const FakeConfig(scenario: FakeScenario.empty));
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text(SummitClimbScreen.noQuestionsTitle), findsOneWidget);
  });

  testWidgets('the error scenario offers a retry', (tester) async {
    await _open(tester, config: const FakeConfig(scenario: FakeScenario.error));
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('fits 360 wide: question, camp and results', (tester) async {
    await _open(tester, size: const Size(360, 740));
    _dice.roll = (p) => p == SummitMate.mika.accuracy;
    await _tapText(tester, SummitClimbScreen.askLabel);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 3; i++) {
      await _answer(tester, right: true);
    }
    expect(find.text('Camp 1 reached!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    _ctl(tester).vote(SummitGear.rope);
    await _run(tester);
    expect(tester.takeException(), isNull);
  });
}
