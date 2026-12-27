import 'dart:async';

import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/streak_race_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/streak_race_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/streak_sounds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;
import 'recording_sound_player.dart';

/// A Streak Run race on screen (D-37): the handoff from the room, the
/// racers strip, waiting for the others, watching, the results, play
/// again and leaving.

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

/// Ara answers as the test says (right by default), once released.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {required this.waits}) : super(wait: waits.call);

  final _Waits waits;
  bool right = true;

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    await waits(Duration.zero);
    final correct = request.correctOption!;
    return RushReply(option: right ? correct : (correct == 0 ? 1 : 0));
  }
}

late _Waits _waits;
late _Scripted _rooms;
late RecordingSoundPlayer _sounds;

/// A race room with Ara in it, ready; started when [start].
Future<String> _room({bool start = true}) async {
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.streakRace,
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
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: location,
    size: size,
    overrides: [
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      soundPlayerProvider.overrideWithValue(_sounds = RecordingSoundPlayer()),
      streakRunClockProvider.overrideWithValue(false),
    ],
  );
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(StreakRaceScreen)));

StreakRaceState _race(WidgetTester tester, String code) =>
    _container(tester).read(streakRaceControllerProvider(code)).requireValue;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _onCard(String id, String text) => find.descendant(
  of: find.byKey(StreakRaceScreen.racerKeyOf(id)),
  matching: find.text(text),
);

/// Answers the question on screen ([right] or not), lets Ara answer and
/// moves on after the reveal.
Future<void> _answer(
  WidgetTester tester,
  String code, {
  required bool right,
}) async {
  final q = _race(tester, code).question;
  final option = right ? q.correctIndex : (q.correctIndex == 0 ? 1 : 0);
  await _tap(tester, find.text(q.options[option]).first);
  await _waits.release(tester);
  await tester.pump(StreakRaceScreen.revealDelay);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    _waits = _Waits();
    _rooms = _Scripted(FakeConfig.instant, waits: _waits);
  });

  test('copy: waiting, places and standings', () {
    const ara = StreakRacer(id: 'a', name: 'Ara Dela Cruz');
    const bea = StreakRacer(id: 'b', name: 'Bea Lim');
    const eya = StreakRacer(id: 'e', name: 'Eya Santos');
    expect(StreakRaceScreen.waitingOf([ara]), 'Waiting for Ara');
    expect(StreakRaceScreen.waitingOf([ara, bea]), 'Waiting for Ara and Bea');
    expect(
      StreakRaceScreen.waitingOf([ara, bea, eya]),
      'Waiting for 3 players',
    );
    expect([1, 2, 3, 4, 11, 12, 13, 21, 22].map(StreakRaceScreen.ordinalOf), [
      '1st',
      '2nd',
      '3rd',
      '4th',
      '11th',
      '12th',
      '13th',
      '21st',
      '22nd',
    ]);
    expect(
      StreakRaceScreen.standingLineOf(
        const StreakRacer(id: 'a', name: 'A', score: 1250, bestCombo: 4),
      ),
      '1,250 pts · best combo x4',
    );
    expect(
      StreakRaceScreen.standingLineOf(
        const StreakRacer(id: 'a', name: 'A', left: true),
      ),
      'Left the race',
    );
  });

  testWidgets('Start in a race room opens the race', (tester) async {
    final code = await _room(start: false);
    await _pump(tester, location: Routes.rushRoom(code));
    expect(find.text('Start match (2 of 2 ready)'), findsOneWidget);
    await _tap(tester, find.byKey(RushRoomScreen.startKey));
    expect(find.byType(StreakRaceScreen), findsOneWidget);
    expect(find.text(StreakRaceScreen.title), findsOneWidget);
    expect(_onCard('ara-dela-cruz', 'Ara'), findsOneWidget);
  });

  testWidgets('sounds: right answers ring higher with the combo', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.streakRace(code));
    expect(_sounds.loaded.toSet(), StreakSounds.all.toSet());
    await _answer(tester, code, right: true);
    await _answer(tester, code, right: true);
    await _answer(tester, code, right: false);
    expect(_sounds.take(), [
      AppSound.correct,
      AppSound.streak2,
      AppSound.streakLost,
    ]);
  });

  testWidgets('the user answers, waits for Ara, and the next question comes', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.streakRace(code));
    final race = _race(tester, code);
    final me = race.me.id;
    expect(_onCard(me, 'You'), findsOneWidget);
    expect(_onCard(me, StreakRaceScreen.answeringLabel), findsOneWidget);
    expect(
      _onCard('ara-dela-cruz', StreakRaceScreen.answeringLabel),
      findsOneWidget,
    );
    expect(
      find.text('15 seconds left · 1 of ${race.questions.length}'),
      findsOneWidget,
    );

    final q = race.question;
    await _tap(tester, find.text(q.options[q.correctIndex]).first);
    expect(_onCard(me, StreakRaceScreen.answeredLabel), findsOneWidget);
    expect(find.text('Waiting for Ara'), findsOneWidget);
    expect(find.text('50 pts'), findsOneWidget);

    await _waits.release(tester);
    expect(_onCard(me, StreakRaceScreen.rightLabel), findsOneWidget);
    expect(
      _onCard('ara-dela-cruz', StreakRaceScreen.rightLabel),
      findsOneWidget,
    );
    expect(find.text('Waiting for Ara'), findsNothing);

    await tester.pump(StreakRaceScreen.revealDelay);
    await tester.pumpAndSettle();
    expect(
      find.text('15 seconds left · 2 of ${race.questions.length}'),
      findsOneWidget,
    );
  });

  testWidgets('out of lives the user watches; the race ends in standings', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.streakRace(code));
    for (var i = 0; i < StreakRunRules.lives; i++) {
      await _answer(tester, code, right: false);
    }
    expect(find.text(StreakRaceScreen.watchingTitle), findsOneWidget);
    expect(
      _onCard(_race(tester, code).me.id, StreakRaceScreen.outLabel),
      findsOneWidget,
    );

    // Ara misses three and the race ends.
    _rooms.right = false;
    for (var i = 0; i < StreakRunRules.lives; i++) {
      await _waits.release(tester);
      await tester.pump(StreakRaceScreen.revealDelay);
      await tester.pumpAndSettle();
    }
    expect(find.text('You came 2nd'), findsOneWidget);
    expect(find.text(StreakRaceScreen.standingsTitle), findsOneWidget);
    expect(
      find.byKey(StreakRaceScreen.standingKeyOf('ara-dela-cruz')),
      findsOneWidget,
    );
    expect(find.text('Missed (3)'), findsOneWidget);
    expect(
      (await _rooms.watchRoom(code).first).status,
      RushRoomStatus.finished,
    );

    await _tap(tester, find.text(StreakRaceScreen.playAgainLabel));
    expect(find.byType(RushRoomScreen), findsOneWidget);
    expect((await _rooms.watchRoom(code).first).status, RushRoomStatus.open);
  });

  testWidgets('a clean race is won', (tester) async {
    final code = await _room();
    await _pump(tester, location: Routes.streakRace(code));
    _rooms.right = false;
    final total = _race(tester, code).questions.length;
    for (var i = 0; i < total; i++) {
      final race = _race(tester, code);
      if (race.finished) break;
      if (race.myMark == RaceMark.pending) {
        await _answer(tester, code, right: true);
      } else {
        await _waits.release(tester);
        await tester.pump(StreakRaceScreen.revealDelay);
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('You won the race!'), findsOneWidget);
    expect(find.text(StreakRaceScreen.playAgainLabel), findsOneWidget);
  });

  testWidgets('leaving asks first; Leave takes the user out of the room', (
    tester,
  ) async {
    final code = await _room();
    await _pump(tester, location: Routes.rushRoom(code));
    await tester.pumpAndSettle();
    expect(find.byType(StreakRaceScreen), findsOneWidget);

    await _tap(tester, find.byTooltip(StreakRaceScreen.closeLabel));
    expect(find.text(StreakRaceScreen.leaveBody), findsOneWidget);
    await _tap(tester, find.byKey(LeaveGameSheet.stayKey));
    expect(find.byType(StreakRaceScreen), findsOneWidget);

    await _tap(tester, find.byTooltip(StreakRaceScreen.closeLabel));
    await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
    expect(find.byType(StreakRaceScreen), findsNothing);
    final room = await _rooms.watchRoom(code).first;
    expect(room.me?.state ?? RushSeatState.left, RushSeatState.left);
  });

  for (final (width, scale) in const [(360.0, 1.3), (428.0, 1.0)]) {
    testWidgets('the race fits $width at ×$scale', (tester) async {
      setTextScale(tester, scale);
      final code = await _room();
      await _pump(
        tester,
        location: Routes.streakRace(code),
        size: Size(width, 760),
      );
      final q = _race(tester, code).question;
      await _tap(tester, find.text(q.options[q.correctIndex]).first);
      expect(tester.takeException(), isNull);
    });
  }
}
