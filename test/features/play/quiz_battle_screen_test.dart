import 'dart:async';
import 'dart:math';

import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/application/quiz_battle_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_battle_screen.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/battle_card_parts.dart';
import 'package:classmeet/features/play/presentation/widgets/frost_overlay.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_battle_sounds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;
import 'recording_sound_player.dart';

/// A Quiz Battle on screen (D-37, D-40): the handoff from the room, the
/// card stops, a round in the arena, waiting for the friend, what the round
/// did, the results, play again and leaving.

/// Waits the test ends when it likes.
class _Waits {
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  Future<void> release(WidgetTester tester) async {
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final done in now) {
        done.complete();
      }
      await tester.pumpAndSettle();
    }
  }
}

/// Ara answers as the test says, in four seconds, once released.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {required this.waits}) : super(wait: waits.call);

  final _Waits waits;
  bool right = true;

  /// Ara's choice at a stop: nothing, unless a test says.
  RushReply shop = const RushReply();

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    await waits(Duration.zero);
    if (request.kind == RushRequestKind.shop) return shop;
    const took = Duration(seconds: 4);
    if (request.typed) {
      return RushReply(text: right ? request.rightText : 'nope', took: took);
    }
    final correct = request.correctOption!;
    return RushReply(
      option: right ? correct : (correct == 0 ? 1 : 0),
      took: took,
    );
  }
}

late _Waits _waits;
late _Scripted _rooms;
late RecordingSoundPlayer _sounds;

/// A battle room with Ara in it, ready; started when [start].
Future<String> _room({bool start = true}) async {
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.quizBattle,
  );
  await _rooms.invite(room.code, 'ara-dela-cruz');
  while (_waits.pending.isNotEmpty) {
    final now = [..._waits.pending];
    _waits.pending.clear();
    for (final done in now) {
      done.complete();
    }
    // Not pumpEventQueue: it never ends in a widget test's fake time.
    for (var i = 0; i < 20; i++) {
      await Future<void>.value();
    }
  }
  if (start) await _rooms.start(room.code);
  return room.code;
}

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  Size size = const Size(428, 926),
  DevicePrefs? intros,
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: location,
    size: size,
    playIntros: intros != null,
    overrides: [
      if (intros != null) devicePrefsProvider.overrideWithValue(intros),
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      soundPlayerProvider.overrideWithValue(_sounds = RecordingSoundPlayer()),
      streakRunClockProvider.overrideWithValue(false),
      quizBattleRandomProvider.overrideWithValue(Random(1)),
    ],
  );
}

QuizBattleState _battle(WidgetTester tester, String code) =>
    ProviderScope.containerOf(
      tester.element(find.byType(QuizBattleScreen)),
    ).read(quizBattleControllerProvider(code)).requireValue;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Answers the round on screen ([right] or not), typed or picked.
Future<void> _answer(
  WidgetTester tester,
  String code, {
  required bool right,
}) async {
  final round = _battle(tester, code).round!;
  if (round.isTyped) {
    final box = find.byType(TextField);
    await tester.ensureVisible(box);
    await tester.enterText(box, right ? round.answer : 'not it');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  } else {
    final wrong = round.correctIndex == 0 ? 1 : 0;
    await _tap(
      tester,
      find.byKey(
        QuizBattleScreen.optionKey(right ? round.correctIndex : wrong),
      ),
    );
  }
}

/// Lets Ara answer, then waits out the reveal (and passes a stop next).
Future<void> _reveal(WidgetTester tester) async {
  await _waits.release(tester);
  await tester.pump(QuizBattleScreen.revealDelay);
  await tester.pumpAndSettle();
  await _passStop(tester);
}

/// At a stop: Ready, Ara's choice, both cards, and on to the round.
Future<void> _passStop(WidgetTester tester) async {
  final ready = find.byKey(BattleStopPanel.readyKey);
  if (ready.evaluate().isEmpty) return;
  await _tap(tester, ready);
  await _waits.release(tester);
  await tester.pump(QuizBattleScreen.stopRevealDelay);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    _waits = _Waits();
    _rooms = _Scripted(FakeConfig.instant, waits: _waits);
  });

  testWidgets('Start in a battle room opens the battle', (tester) async {
    final code = await _room(start: false);
    await _pump(tester, location: Routes.rushRoom(code));
    expect(find.text('Quiz Battle room'), findsOneWidget);
    await _tap(tester, find.byKey(RushRoomScreen.startKey));
    expect(find.byType(QuizBattleScreen), findsOneWidget);
    expect(find.text(QuizBattleScreen.title), findsOneWidget);
    expect(find.text('Pick a free card'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget, reason: 'the arena tag');
    await _passStop(tester);
    expect(find.text('Round 1 · 20 seconds left'), findsOneWidget);
  });

  testWidgets('sounds: the answer, then the blow at the reveal', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    expect(_sounds.loaded.toSet(), QuizBattleSounds.all.toSet());
    await _passStop(tester);
    final typed = _battle(tester, code).round!.isTyped;
    _sounds.take();
    await _answer(tester, code, right: true);
    expect(_sounds.take(), [typed ? AppSound.tap : AppSound.correct]);
    await _waits.release(tester);
    expect(_sounds.take(), [if (typed) AppSound.correct, AppSound.hit]);
  });

  testWidgets('a round: waiting for Ara, then who was faster', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    await _passStop(tester);
    await _answer(tester, code, right: true);
    expect(find.text('Waiting for Ara'), findsOneWidget);
    await _waits.release(tester);
    expect(find.text('Waiting for Ara'), findsNothing);
    expect(find.text('You were faster!'), findsOneWidget);
    expect(find.text('Ara loses a heart.'), findsOneWidget);
    expect(find.text('Points: you +2 · Ara +1'), findsOneWidget);
    expect(_battle(tester, code).rivalHearts, QuizBattleRules.hearts - 1);

    await tester.pump(QuizBattleScreen.revealDelay);
    await tester.pumpAndSettle();
    expect(find.text('Round 2 · 20 seconds left'), findsOneWidget);

    // Wrong: Ara hits; what the user answered and the right answer show.
    final round = _battle(tester, code).round!;
    await _answer(tester, code, right: false);
    await _waits.release(tester);
    expect(find.text('Ara got it right'), findsOneWidget);
    expect(find.text('You lose a heart.'), findsOneWidget);
    final given = round.isTyped
        ? 'not it'
        : round.options[_battle(tester, code).picked];
    expect(
      tester.widget<Text>(find.byKey(QuizBattleScreen.yourAnswerKey)).data,
      'Your answer: $given',
    );
    expect(find.text('Correct answer: ${round.correctText}.'), findsOneWidget);
  });

  testWidgets('nobody right shows the answer', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    await _passStop(tester);
    _rooms.right = false;
    await _answer(tester, code, right: false);
    await _waits.release(tester);
    final answer = _battle(tester, code).round!.correctText;
    expect(find.text('Nobody got it right'), findsOneWidget);
    expect(find.text('The answer was "$answer".'), findsOneWidget);
  });

  testWidgets('eight hits win; Play again goes back to the room', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    await _passStop(tester);
    _rooms.right = false;
    for (var i = 0; i < QuizBattleRules.hearts; i++) {
      await _answer(tester, code, right: true);
      await _reveal(tester);
    }
    expect(find.text('You won the battle!'), findsOneWidget);
    expect(find.text('After 8 rounds.'), findsOneWidget);
    expect(find.text('You 8 · Ara 0'), findsOneWidget);
    expect(find.text('Missed (0)'), findsOneWidget);
    expect(
      (await _rooms.watchRoom(code).first).status,
      RushRoomStatus.finished,
    );
    await _tap(tester, find.text(QuizBattleScreen.playAgainLabel));
    expect(find.byType(RushRoomScreen), findsOneWidget);
  });

  testWidgets('losing every heart: Ara won', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    await _passStop(tester);
    for (var i = 0; i < QuizBattleRules.hearts; i++) {
      await _answer(tester, code, right: false);
      await _reveal(tester);
    }
    expect(find.text('Ara won the battle'), findsOneWidget);
    expect(find.text('Missed (8)'), findsOneWidget);
  });

  testWidgets('leaving asks first; Leave takes the user out of the room', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    await _passStop(tester);
    await _tap(tester, find.byTooltip(QuizBattleScreen.closeLabel));
    expect(find.text(QuizBattleScreen.leaveBody), findsOneWidget);
    await _tap(tester, find.byKey(LeaveGameSheet.stayKey));
    expect(find.byType(QuizBattleScreen), findsOneWidget);
    await _tap(tester, find.byTooltip(QuizBattleScreen.closeLabel));
    await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
    expect(find.byType(QuizBattleScreen), findsNothing);
  });

  test('copy', () {
    const base = QuizBattleState(
      rivalId: 'a',
      rivalName: 'Ara Dela Cruz',
      round: null,
      roundNo: 7,
      secondsLeft: 12,
    );
    expect(QuizBattleScreen.clockLineOf(base), 'Round 7 · 12 seconds left');
    expect(QuizBattleScreen.waitingOf(base), 'Waiting for Ara');
    expect(
      QuizBattleScreen.outcomeTitleOf(
        base.copyWith(
          myRight: true,
          rivalRight: true,
          outcome: BattleOutcome.rivalHit,
        ),
      ),
      'Ara was faster',
    );
    expect(
      QuizBattleScreen.outcomeMessageOf(
        base.copyWith(mySeconds: 3, outcome: BattleOutcome.tie),
      ),
      'You both answered in 3 seconds. Nobody is hit.',
    );
    expect(
      QuizBattleScreen.resultTitleOf(base.copyWith(rivalLeft: true)),
      'You won the battle!',
    );
    expect(
      QuizBattleScreen.resultLineOf(base.copyWith(rivalLeft: true)),
      'Ara left the battle.',
    );
    expect(QuizBattleScreen.resultTitleOf(base), "It's a draw");
    expect(
      QuizBattleScreen.resultLineOf(base),
      'Time ran out after 7 rounds: the most hearts left wins.',
    );
  });

  for (final (width, scale) in const [(360.0, 1.3), (428.0, 1.0)]) {
    testWidgets('the battle fits $width at ×$scale', (tester) async {
      setTextScale(tester, scale);
      final code = await _room();
      await _pump(
        tester,
        location: Routes.quizBattleRoom(code),
        size: Size(width, 760),
      );
      await _tap(tester, find.byKey(BattleStopPanel.buyKey(0)));
      expect(tester.takeException(), isNull, reason: 'the stop fits');
      await _passStop(tester);
      await _answer(tester, code, right: true);
      await _waits.release(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the free stop: take a card, play it, both cards show', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.quizBattleRoom(code));
    expect(
      find.text(BattleStopPanel.handTitleOf(const BattleSide())),
      findsOneWidget,
    );
    expect(find.text(BattleStopPanel.emptyHand), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    await _tap(tester, find.byKey(BattleStopPanel.buyKey(0)));
    expect(find.text(BattleStopPanel.boughtLabel), findsOneWidget);
    expect(find.text('Your hand (1/3)'), findsOneWidget);
    expect(find.text(BattleStopPanel.keepLabel), findsOneWidget);
    expect(
      find.byKey(BattleStopPanel.buyKey(1)),
      findsOneWidget,
      reason: 'shown, but one free card only',
    );
    expect(_battle(tester, code).stop!.bought, {0});
    await _tap(tester, find.byKey(BattleStopPanel.handKey(0)));
    expect(find.text('Play Shield'), findsOneWidget);
    _rooms.shop = const RushReply(buys: ['freeze'], item: 'freeze');
    await _tap(tester, find.byKey(BattleStopPanel.readyKey));
    expect(find.text('Waiting for Ara'), findsOneWidget);
    await _waits.release(tester);
    expect(find.text('You played Shield'), findsOneWidget);
    expect(find.text('Ara played Freeze'), findsOneWidget);
    final b = _battle(tester, code);
    expect(b.me.shield, isTrue);
    expect(b.me.frozen, isTrue);
    expect(find.text('Shield'), findsOneWidget, reason: 'the effect chip');
    FrostOverlay frost() =>
        tester.widget(find.byKey(QuizBattleScreen.frostKey));
    expect(frost().frozen, isFalse);
    await tester.pump(QuizBattleScreen.stopRevealDelay);
    // Not settled: the snowflakes keep falling while the ice holds.
    await tester.pump();
    await tester.pump(FrostOverlay.creepTime);
    expect(find.text('Round 1 · 20 seconds left'), findsOneWidget);
    expect(
      find.textContaining('Frozen: your answer unlocks in 5 seconds'),
      findsOneWidget,
    );
    expect(frost().frozen, isTrue, reason: 'ice over the screen');
  });

  test('copy of the cards', () {
    const base = QuizBattleState(
      rivalId: 'a',
      rivalName: 'Ara Dela Cruz',
      round: null,
      myGain: 1,
      rivalGain: 2,
    );
    expect(QuizBattleScreen.pointsLineOf(base), 'Points: you +1 · Ara +2');
    expect(
      battleHitLineOf(
        const BattleHit(byMe: true, onMe: false, hearts: 2),
        'Ara',
      ),
      'Ara loses 2 hearts.',
    );
    expect(
      battleHitLineOf(
        const BattleHit(byMe: false, onMe: true, hearts: 0, blocked: true),
        'Ara',
      ),
      'Your Shield blocked it.',
    );
    expect(
      battleHitLineOf(
        const BattleHit(byMe: true, onMe: true, hearts: 1, returned: true),
        'Ara',
      ),
      "Ara's Reverse sent it back: you lose a heart.",
    );
    expect(
      battleHitLineOf(
        const BattleHit(
          byMe: false,
          onMe: false,
          hearts: 1,
          returned: true,
          card: true,
        ),
        'Ara',
      ),
      "Your Reverse sent Ara's Strike back: Ara loses a heart.",
    );
    expect(BattlePath.describe(1, true), 'Card stop 1, before question 1.');
    expect(
      BattlePath.describe(1, false),
      'Question 1. Card stop in 2 more questions.',
    );
    expect(BattlePath.describe(3, false), 'Question 3. Card stop after it.');
    expect(
      battleHitLineOf(
        const BattleHit(byMe: true, onMe: false, hearts: 1, card: true),
        'Ara',
      ),
      'Your Strike: Ara loses a heart.',
    );
    expect(
      BattleSides.lineOf(const BattleSide(points: 1)),
      '1 point · 0 cards',
    );
  });

  group('guide and cards (D-47)', () {
    PowerCard? popup(WidgetTester tester) {
      final found = find.byType(PowerCardPopup);
      return found.evaluate().isEmpty
          ? null
          : tester.widget<PowerCardPopup>(found).card;
    }

    Future<void> gotIt(WidgetTester tester) async {
      await tester.tap(find.byKey(PowerCardPopup.doneKey));
      await tester.pumpAndSettle();
    }

    testWidgets('the guide first, then each new card of the stop in full', (
      tester,
    ) async {
      final prefs = MemoryDevicePrefs();
      final code = await _room();
      await _pump(tester, location: Routes.quizBattleRoom(code), intros: prefs);
      expect(find.byType(GameGuideView), findsOneWidget);
      expect(find.text('Right and fast'), findsOneWidget);
      await tester.tap(find.byKey(GameGuideView.skipKey));
      await tester.pumpAndSettle();
      expect(prefs.getString(PrefKeys.playSeenGuides), 'quizBattle');

      final dealt = <String>[];
      for (var card = popup(tester); card != null; card = popup(tester)) {
        dealt.add(card.id);
        expect(card.kicker, QuizBattleScreen.freeKicker);
        await gotIt(tester);
      }
      expect(dealt, ['card.shield', 'card.freeze', 'card.hint']);
      expect(
        prefs.getString(PrefKeys.playSeenCards),
        'card.shield,card.freeze,card.hint',
      );
      expect(_battle(tester, code).stop, isNotNull);
    });

    testWidgets('the next round waits while a card is up', (tester) async {
      final code = await _room();
      await _pump(
        tester,
        location: Routes.quizBattleRoom(code),
        intros: MemoryDevicePrefs({PrefKeys.playSeenGuides: 'quizBattle'}),
      );
      expect(popup(tester)?.id, 'card.shield');
      // Done at the stop under the cards, and Ara too.
      final ctl = ProviderScope.containerOf(
        tester.element(find.byType(QuizBattleScreen)),
      ).read(quizBattleControllerProvider(code).notifier);
      ctl
        ..buy(0)
        ..ready();
      await _waits.release(tester);
      expect(_battle(tester, code).stop!.revealed, isTrue);
      await tester.pump(QuizBattleScreen.stopRevealDelay * 2);
      await tester.pumpAndSettle();
      expect(_battle(tester, code).stop, isNotNull, reason: 'it waits');

      while (popup(tester) != null) {
        await gotIt(tester);
      }
      expect(_battle(tester, code).stop, isNull, reason: 'the round began');
    });

    testWidgets("the friend's card seen before slides in as a strip", (
      tester,
    ) async {
      final code = await _room();
      await _pump(
        tester,
        location: Routes.quizBattleRoom(code),
        intros: MemoryDevicePrefs({
          PrefKeys.playSeenGuides: 'quizBattle',
          PrefKeys.playSeenCards: 'card.shield,card.freeze,card.hint',
        }),
      );
      expect(popup(tester), isNull, reason: 'every offer was seen');
      _rooms.shop = const RushReply(buys: ['freeze'], item: 'freeze');
      await _tap(tester, find.byKey(BattleStopPanel.readyKey));
      await _waits.release(tester);
      final strip = tester.widget<PowerCardStrip>(find.byType(PowerCardStrip));
      expect(strip.card.kicker, 'Ara played');
      expect(strip.card.title, 'Freeze');
      expect(popup(tester), isNull);
    });

    testWidgets('a tap on an offer shows it in full', (tester) async {
      final code = await _room();
      await _pump(tester, location: Routes.quizBattleRoom(code));
      expect(popup(tester), isNull, reason: 'intros are off');
      await _tap(tester, find.byKey(BattleStopPanel.offerKey(1)));
      expect(popup(tester)?.title, 'Freeze');
      expect(find.text(BattleCard.freeze.effect), findsOneWidget);
      await gotIt(tester);
      expect(popup(tester), isNull);
    });

    testWidgets('? opens the guide', (tester) async {
      final code = await _room();
      await _pump(tester, location: Routes.quizBattleRoom(code));
      await _tap(tester, find.byKey(QuizBattleScreen.guideKey));
      expect(find.byType(GameGuideView), findsOneWidget);
    });
  });
}
