import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// A Summit Climb with friends on screen (D-52): the handoff from the
/// room, waiting for a friend, asking them, a friend pulling you up,
/// someone away, the camp vote, leaving, and climbing again.

/// Waits the test ends when it likes.
class _Waits {
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  /// Ends every wait (and those they start) in fake time.
  Future<void> release(WidgetTester tester) async {
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final done in now) {
        done.complete();
      }
      await _run(tester, 100);
    }
  }
}

/// Ara answers as the test says (right by default) and votes Lantern,
/// once released.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {required this.waits}) : super(wait: waits.call);

  final _Waits waits;
  bool right = true;

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    await waits(Duration.zero);
    if (request.kind == RushRequestKind.pick) {
      return const RushReply(choice: 'lantern');
    }
    final correct = request.correctOption!;
    return RushReply(option: right ? correct : (correct == 0 ? 1 : 0));
  }
}

/// Computer classmates who always miss and never slip, a deck in order.
final class _Dice implements SummitDice {
  @override
  bool chance(double p) => false;

  @override
  int below(int n) => n - 1;
}

const _ara = 'ara-dela-cruz';

late _Waits _waits;
late _Scripted _rooms;

/// A Summit room with Ara and a computer classmate, started.
Future<String> _room() async {
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.summitClimb,
  );
  await _rooms.invite(room.code, _ara);
  await _rooms.addComputer(room.code, RushLevel.sophomore);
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
  await _rooms.start(room.code);
  return room.code;
}

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: location,
    size: size,
    overrides: [
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      summitClimbClockProvider.overrideWithValue(false),
      summitDiceProvider.overrideWithValue(_Dice()),
    ],
  );
  await _run(tester);
}

/// Lets [ms] of animation run in frames (a slipped owl never settles).
Future<void> _run(WidgetTester tester, [int ms = 800]) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SummitClimbScreen)));

SummitClimbState _climb(WidgetTester tester, String code) => _container(
  tester,
).read(summitRoomClimbControllerProvider(code)).requireValue;

SummitClimbController _ctl(WidgetTester tester, String code) =>
    _container(tester).read(summitRoomClimbControllerProvider(code).notifier);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await _run(tester, 100);
  await tester.tap(finder);
  await _run(tester);
}

/// Taps the right answer, or a wrong one.
Future<void> _pick(
  WidgetTester tester,
  String code, {
  required bool right,
}) async {
  final s = _climb(tester, code);
  final q = s.question;
  final wrong = [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.correctIndex && !s.hidden.contains(i)) i,
  ].first;
  await _tap(tester, find.text(q.options[right ? q.correctIndex : wrong]));
}

/// Answers, lets Ara answer and moves on after the reveal.
Future<void> _answer(
  WidgetTester tester,
  String code, {
  required bool right,
}) async {
  await _pick(tester, code, right: right);
  await _waits.release(tester);
  await tester.pump(SummitClimbScreen.feedbackDelay);
  await _run(tester);
}

void main() {
  setUp(() {
    _waits = _Waits();
    _rooms = _Scripted(FakeConfig.instant, waits: _waits);
  });

  testWidgets('the room hands off to the climb; you wait for Ara', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.rushRoom(code));
    expect(find.byType(SummitClimbScreen), findsOneWidget);
    final s = _climb(tester, code);
    expect(s.team.first.name, 'Ara');
    expect(find.text('Ara'), findsWidgets);
    expect(find.text(s.team.last.name), findsWidgets);

    await _pick(tester, code, right: true);
    expect(
      find.text('Waiting for Ara · ${SummitClimbRules.secondsPerQuestion} s'),
      findsOneWidget,
    );
    await _waits.release(tester);
    expect(find.textContaining('Waiting for'), findsNothing);
    await tester.pump(SummitClimbScreen.feedbackDelay);
    await _run(tester);
    expect(_climb(tester, code).step, 1);
  });

  testWidgets('asking the team asks Ara, then shows her answer', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.summitClimbRoom(code));
    await _tap(tester, find.text(SummitClimbScreen.askLabel));
    expect(find.text(SummitClimbScreen.askingOf('Ara')), findsOneWidget);
    await _waits.release(tester);
    final q = _climb(tester, code).question;
    expect(
      find.text('Ara suggests ${q.options[q.correctIndex]}'),
      findsOneWidget,
    );
  });

  testWidgets('when you slip, the others pull with you', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.summitClimbRoom(code));
    await _answer(tester, code, right: false);
    final s = _climb(tester, code);
    expect(s.slip?.isYou, isTrue);
    expect(
      find.text(SummitClimbScreen.slipBodyOf(s.slip!, online: true)),
      findsOneWidget,
    );
    expect(find.textContaining('If nobody pulls'), findsOneWidget);
    expect(
      find.text(SummitClimbScreen.pullingOf(['Ara', s.team.last.name])),
      findsOneWidget,
    );

    await _answer(tester, code, right: false);
    expect(find.text('Ara pulled you up!'), findsOneWidget);
  });

  testWidgets('someone away is marked; a computer climbs for them', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.summitClimbRoom(code));
    await _rooms.setAway(code, _ara, away: true);
    await _run(tester);
    expect(find.text(SummitClimbScreen.awayNote), findsOneWidget);
    expect(_climb(tester, code).pending, isEmpty);
  });

  testWidgets('at camp you wait for Ara\'s vote', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.summitClimbRoom(code));
    while (_climb(tester, code).phase == SummitPhase.question) {
      await _answer(tester, code, right: true);
    }
    expect(_climb(tester, code).phase, SummitPhase.camp);
    await _tap(tester, find.text(SummitClimbScreen.voteLabel).first);
    expect(
      find.text("Waiting for Ara's vote · ${SummitClimbRules.voteSeconds} s"),
      findsOneWidget,
    );
    final votes = find.widgetWithText(AppButton, SummitClimbScreen.voteLabel);
    expect(
      tester.widgetList<AppButton>(votes).every((b) => b.onPressed == null),
      isTrue,
      reason: 'your vote is in',
    );
    _ctl(tester, code).tick();
    await _run(tester, 100);
    expect(
      find.text(
        "Waiting for Ara's vote · ${SummitClimbRules.voteSeconds - 1} s",
      ),
      findsOneWidget,
    );
    await _waits.release(tester);
    expect(_climb(tester, code).gear, isNotNull);
    expect(find.text(SummitClimbScreen.climbOnLabel), findsOneWidget);
  });

  testWidgets('leaving asks first, then leaves the room', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.summitClimbRoom(code));
    await _tap(tester, find.byTooltip(SummitClimbScreen.closeLabel));
    expect(find.text(SummitClimbScreen.leaveRoomBody), findsOneWidget);
    await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
    expect(find.byType(SummitClimbScreen), findsNothing);
    final room = await _rooms.watchRoom(code).first;
    expect(room.me?.state ?? RushSeatState.left, RushSeatState.left);
  });

  testWidgets('the climb ends for everyone; climb again opens the room', (
    tester,
  ) async {
    final code = await _room();
    _rooms.right = false;
    await _pump(tester, location: Routes.summitClimbRoom(code));
    while (!_climb(tester, code).finished) {
      await _answer(tester, code, right: false);
    }
    final phase = _climb(tester, code).phase;
    expect(
      find.text(
        phase == SummitPhase.snapped
            ? SummitClimbScreen.snappedTitle
            : SummitClimbScreen.stormedTitle,
      ),
      findsOneWidget,
    );
    expect(
      (await _rooms.watchRoom(code).first).status,
      RushRoomStatus.finished,
    );
    await _tap(tester, find.text(SummitClimbScreen.climbAgainLabel));
    expect(find.byType(RushRoomScreen), findsOneWidget);
    expect((await _rooms.watchRoom(code).first).status, RushRoomStatus.open);
  });

  for (final (width, scale) in const [(360.0, 1.3), (428.0, 1.0)]) {
    testWidgets('waiting fits $width at ×$scale', (tester) async {
      setTextScale(tester, scale);
      final code = await _room();
      await _pump(
        tester,
        location: Routes.summitClimbRoom(code),
        size: Size(width, 760),
      );
      await _pick(tester, code, right: true);
      expect(find.textContaining('Waiting for Ara'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
