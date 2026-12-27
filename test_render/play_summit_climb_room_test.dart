import 'dart:async';
import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// A Summit Climb with friends (D-52): Ara and a computer classmate on the
/// rope, at the moments a room adds.
///
/// ```
/// flutter test --enable-impeller test_render/play_summit_climb_room_test.dart
/// ```
/// → `design/renders/summit-climb-room/`.

/// Ara answers right and votes Lantern, once the render lets her.
class _Scripted extends FakeRushRoomRepository {
  _Scripted() : super(FakeConfig.instant, wait: _hold);

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    await _hold(Duration.zero);
    if (request.kind == RushRequestKind.pick) {
      return const RushReply(choice: 'lantern');
    }
    return RushReply(option: request.correctOption);
  }
}

final _held = <Completer<void>>[];

Future<void> _hold(Duration _) {
  final done = Completer<void>();
  _held.add(done);
  return done.future;
}

/// Computer classmates who miss and never slip; the deck in order.
final class _Dice implements SummitDice {
  @override
  bool chance(double p) => false;

  @override
  int below(int n) => n - 1;
}

void main() {
  late rive.File file;
  setUpAll(() async {
    await rive.RiveNative.init();
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  Future<void> frames(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> release(WidgetTester tester) async {
    while (_held.isNotEmpty) {
      final now = [..._held];
      _held.clear();
      for (final done in now) {
        done.complete();
      }
      await frames(tester, 100);
    }
  }

  Future<void> shot(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester tester, String code) moment,
  ) async {
    _held.clear();
    final rooms = _Scripted();
    final room = await rooms.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
      game: RoomGame.summitClimb,
    );
    await rooms.invite(room.code, 'ara-dela-cruz');
    await rooms.addComputer(room.code, RushLevel.sophomore);
    while (_held.isNotEmpty) {
      final now = [..._held];
      _held.clear();
      for (final done in now) {
        done.complete();
      }
      for (var i = 0; i < 20; i++) {
        await Future<void>.value();
      }
    }
    await rooms.start(room.code);
    await renderScreen(
      tester,
      'summit-climb-room/$name',
      SummitClimbScreen.room(code: room.code),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
        bossFightArtProvider.overrideWith((_) => file),
        summitClimbClockProvider.overrideWithValue(false),
        summitDiceProvider.overrideWithValue(_Dice()),
        playIntrosProvider.overrideWithValue(false),
      ],
      fullPage: true,
      settle: false,
      prepare: (tester) async {
        await frames(tester, 100);
        await moment(tester, room.code);
        await frames(tester, 1200);
      },
    );
  }

  SummitClimbController ctl(WidgetTester tester, String code) =>
      ProviderScope.containerOf(
        tester.element(find.byType(SummitClimbScreen)),
      ).read(summitRoomClimbControllerProvider(code).notifier);

  SummitClimbState climb(WidgetTester tester, String code) =>
      ProviderScope.containerOf(
        tester.element(find.byType(SummitClimbScreen)),
      ).read(summitRoomClimbControllerProvider(code)).requireValue;

  testWidgets('1 · waiting for Ara', (tester) async {
    await shot(tester, '1_waiting', (tester, code) async {
      final q = climb(tester, code).question;
      ctl(tester, code).answer(q.correctIndex);
      for (var i = 0; i < 6; i++) {
        ctl(tester, code).tick();
      }
    });
  });

  testWidgets('2 · asking Ara', (tester) async {
    await shot(tester, '2_asking', (tester, code) async {
      ctl(tester, code).askTeam();
    });
  });

  testWidgets('3 · Ara pulls you up', (tester) async {
    await shot(tester, '3_pulled', (tester, code) async {
      for (var i = 0; i < 2; i++) {
        final s = climb(tester, code);
        final wrong = s.question.correctIndex == 0 ? 1 : 0;
        ctl(tester, code).answer(wrong);
        await release(tester);
        await ctl(tester, code).next();
        await frames(tester, 100);
      }
    });
  });

  testWidgets('4 · camp, waiting for her vote', (tester) async {
    await shot(tester, '4_camp_vote', (tester, code) async {
      while (climb(tester, code).phase == SummitPhase.question) {
        ctl(tester, code).answer(climb(tester, code).question.correctIndex);
        await release(tester);
        await ctl(tester, code).next();
        await frames(tester, 100);
      }
      ctl(tester, code).vote(SummitGear.rope);
      ctl(tester, code).tick();
    });
  });
}
