import 'dart:async';
import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/rush_samples.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/rush_room_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// A Semester Rush room on screen (D-36): creating one from the quiz
/// setup, the host's invites, computers, length and Start, a guest's
/// Ready, joining, leaving, and the closed, unknown and failed states.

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

class _BrokenInvites extends FakeRushRoomRepository {
  _BrokenInvites(super.config, {super.wait});

  @override
  Future<RushRoom> invite(String code, String personId) =>
      Future.error(const RepositoryException('invite failed'));
}

late _Waits _waits;
late FakeRushRoomRepository _rooms;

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
      semesterRushRandomProvider.overrideWithValue(Random(5)),
      semesterRushClockProvider.overrideWithValue(false),
    ],
  );
}

Future<RushRoom> _hostRoom() => _rooms.createRoom(
  quizId: sampleQuizId,
  quizTitle: 'Intro to Computing Quiz',
  length: RushLength.quick,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _inSeat(String id, String text) => find.descendant(
  of: find.byKey(RushRoomScreen.seatKeyOf(id)),
  matching: find.text(text),
);

void main() {
  setUp(() {
    _waits = _Waits();
    _rooms = FakeRushRoomRepository(
      FakeConfig.instant,
      wait: _waits.call,
      random: Random(1),
    );
  });

  testWidgets('Create room on the quiz setup opens the room as host', (
    tester,
  ) async {
    await _pump(
      tester,
      location: Routes.quizSetup(
        sampleQuizId,
        mode: GameMode.semesterRush.name,
      ),
    );
    await _tap(tester, find.text(QuizSetupScreen.createRoomLabel));
    expect(find.byType(RushRoomScreen), findsOneWidget);
    final code = tester
        .widget<RushRoomScreen>(find.byType(RushRoomScreen))
        .code;
    final room = await _rooms.watchRoom(code).first;
    expect(room.iAmHost, isTrue);
    expect(find.text(RushRoomScreen.title), findsOneWidget);
    expect(find.text(code), findsOneWidget);
    expect(find.text('Intro to Computing Quiz'), findsOneWidget);
    expect(find.text('Quick · 8 rounds'), findsWidgets);
    expect(find.text('Players (1 of 6)'), findsOneWidget);
    expect(_inSeat(room.hostId, 'You'), findsOneWidget);
    expect(_inSeat(room.hostId, 'Host'), findsOneWidget);
    expect(find.text('Start match (1 of 1 ready)'), findsOneWidget);
    expect(find.text(RushRoomScreen.needMoreNote), findsOneWidget);
    final start = tester.widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(RushRoomScreen.startKey),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(start.onPressed, isNull);
  });

  testWidgets('the host invites a friend, who joins; Start opens the match', (
    tester,
  ) async {
    final room = await _hostRoom();
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.byKey(RushRoomScreen.inviteKey));
    expect(find.text('Invite friends'), findsWidgets);
    expect(find.text('Ara Dela Cruz'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('rush-invite-ara-dela-cruz')));
    expect(find.text('Invited'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(_inSeat('ara-dela-cruz', 'Invited…'), findsOneWidget);
    expect(find.text('Players (2 of 6)'), findsOneWidget);

    await _waits.release(tester);
    expect(_inSeat('ara-dela-cruz', 'Ready'), findsOneWidget);
    expect(find.text('Start match (2 of 2 ready)'), findsOneWidget);
    expect(find.text(RushRoomScreen.needMoreNote), findsNothing);

    await _tap(tester, find.byKey(RushRoomScreen.startKey));
    expect(find.byType(SemesterRushScreen), findsOneWidget);
    final screen = tester.widget<SemesterRushScreen>(
      find.byType(SemesterRushScreen),
    );
    expect(screen.setup.roomCode, room.code);
    expect(
      (await _rooms.watchRoom(room.code).first).status,
      RushRoomStatus.playing,
    );
  });

  testWidgets('a friend who cannot join; the host takes the seat back', (
    tester,
  ) async {
    final room = await _hostRoom();
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.byKey(RushRoomScreen.inviteKey));
    await _tap(tester, find.byKey(const ValueKey('rush-invite-bea-lim')));
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    await _waits.release(tester);
    expect(_inSeat('bea-lim', "Can't join"), findsOneWidget);
    expect(find.byKey(RushRoomScreen.removeKeyOf(room.hostId)), findsNothing);
    await _tap(tester, find.byKey(RushRoomScreen.removeKeyOf('bea-lim')));
    expect(find.byKey(RushRoomScreen.seatKeyOf('bea-lim')), findsNothing);
  });

  testWidgets('the host adds a computer classmate and sets the length', (
    tester,
  ) async {
    final room = await _hostRoom();
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.byKey(RushRoomScreen.addComputerKey));
    expect(find.text('Answers about 85% right'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('rush-computer-senior')));
    expect(_inSeat('computer-1', 'Rafa'), findsOneWidget);
    expect(_inSeat('computer-1', 'Computer · Senior'), findsOneWidget);
    expect(find.text('Start match (2 of 2 ready)'), findsOneWidget);

    await _tap(tester, find.byKey(RushRoomScreen.lengthKeyOf(RushLength.full)));
    expect((await _rooms.watchRoom(room.code).first).length, RushLength.full);
    expect(find.text('Full · 12 rounds'), findsWidgets);
  });

  group('other games (D-37)', () {
    Future<RushRoom> openFor(RoomGame game) => _rooms.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
      game: game,
    );

    testWidgets('a Quiz Battle room: one friend, no computers, no length', (
      tester,
    ) async {
      final room = await openFor(RoomGame.quizBattle);
      await _pump(tester, location: Routes.rushRoom(room.code));
      expect(find.text('Quiz Battle room'), findsOneWidget);
      expect(find.text('Quiz Battle · 1 on 1'), findsOneWidget);
      expect(find.text('Players (1 of 2)'), findsOneWidget);
      expect(find.byKey(RushRoomScreen.addComputerKey), findsNothing);
      expect(find.text(RushRoomScreen.lengthLabel), findsNothing);
      expect(
        find.byKey(RushRoomScreen.lengthKeyOf(RushLength.quick)),
        findsNothing,
      );
      expect(find.text(RushRoomScreen.needFriendNote), findsOneWidget);
      expect(find.text(RushRoomScreen.needMoreNote), findsNothing);

      await _tap(tester, find.byKey(RushRoomScreen.inviteKey));
      await _tap(
        tester,
        find.byKey(const ValueKey('rush-invite-ara-dela-cruz')),
      );
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      expect(find.text('Players (2 of 2)'), findsOneWidget);
      expect(find.text(RushRoomScreen.fullNote), findsOneWidget);
      await _waits.release(tester);
      expect(_inSeat('ara-dela-cruz', 'Ready'), findsOneWidget);
      expect(find.text('Start match (2 of 2 ready)'), findsOneWidget);
    });

    testWidgets('a race room: up to six friends, no computers', (tester) async {
      final room = await openFor(RoomGame.streakRace);
      await _pump(tester, location: Routes.rushRoom(room.code));
      expect(find.text('Streak Run race room'), findsOneWidget);
      expect(find.text('Streak Run race · up to 6 players'), findsOneWidget);
      expect(find.text('Players (1 of 6)'), findsOneWidget);
      expect(find.byKey(RushRoomScreen.addComputerKey), findsNothing);
      expect(find.text(RushRoomScreen.lengthLabel), findsNothing);
      expect(find.text(RushRoomScreen.needFriendNote), findsOneWidget);
    });

    testWidgets('a Summit Climb room: a rope of 3, computers welcome', (
      tester,
    ) async {
      final room = await openFor(RoomGame.summitClimb);
      await _pump(tester, location: Routes.rushRoom(room.code));
      expect(find.text('Summit Climb room'), findsOneWidget);
      expect(find.text('Summit Climb · a rope of 3'), findsOneWidget);
      expect(find.text('Players (1 of 3)'), findsOneWidget);
      expect(find.byKey(RushRoomScreen.addComputerKey), findsOneWidget);
      expect(find.text(RushRoomScreen.lengthLabel), findsNothing);
      expect(find.text(RushRoomScreen.needMoreNote), findsOneWidget);
      expect(
        RushRoomScreen.inviteTextOf(room),
        contains(
          'Summit Climb with me on ClassMeet: Intro to Computing '
          'Quiz, a rope of 3.',
        ),
      );
    });

    test('the invite text names the game', () async {
      final room = await openFor(RoomGame.quizBattle);
      expect(
        RushRoomScreen.inviteTextOf(room),
        'Play Quiz Battle with me on ClassMeet: Intro to Computing Quiz, '
        '1 on 1. Join with the code ${room.code} '
        '(classmeet.app/rush/${room.code}).',
      );
      final rush = await _hostRoom();
      expect(RushRoomScreen.inviteTextOf(rush), contains('quick · 8 rounds'));
      expect(
        RushRoomScreen.titleOf(RoomGame.semesterRush),
        RushRoomScreen.title,
      );
    });
  });

  testWidgets('Copy invite copies the code and the link', (tester) async {
    final room = await _hostRoom();
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.byKey(RushRoomScreen.copyKey));
    expect(copied, contains(room.code));
    expect(copied, contains('classmeet.app/rush/${room.code}'));
    expect(find.text(RushRoomScreen.copiedNote), findsOneWidget);
  });

  testWidgets('a guest gets ready; the host starts and the match opens', (
    tester,
  ) async {
    await _rooms.joinRoom(sampleRushRoomCode);
    await _pump(tester, location: Routes.rushRoom(sampleRushRoomCode));
    expect(find.text('Waiting for Joshua to start.'), findsOneWidget);
    expect(_inSeat('joshua-reyes', 'Host'), findsOneWidget);
    expect(find.byKey(RushRoomScreen.inviteKey), findsNothing);
    expect(find.byKey(RushRoomScreen.addComputerKey), findsNothing);
    expect(
      find.byKey(RushRoomScreen.removeKeyOf('ara-dela-cruz')),
      findsNothing,
    );
    expect(find.text(RushRoomScreen.readyLabel), findsOneWidget);

    await _tap(tester, find.byKey(RushRoomScreen.readyKey));
    expect(find.text(RushRoomScreen.notReadyLabel), findsOneWidget);
    await _waits.release(tester);
    expect(find.byType(SemesterRushScreen), findsOneWidget);
  });

  testWidgets('a room the student is not in offers to join', (tester) async {
    await _pump(tester, location: Routes.rushRoom(sampleRushRoomCode));
    expect(find.text(RushRoomScreen.notInTitle), findsOneWidget);
    await _tap(tester, find.text(RushRoomScreen.joinLabel));
    expect(find.text('Waiting for Joshua to start.'), findsOneWidget);
    expect(find.text('Players (3 of 6)'), findsOneWidget);
  });

  testWidgets('back asks first; the host leaving closes the room', (
    tester,
  ) async {
    final room = await _hostRoom();
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.bySemanticsLabel('Back'));
    expect(find.text(RushRoomScreen.leaveTitle), findsOneWidget);
    expect(find.text(RushRoomScreen.leaveHostBody), findsOneWidget);
    await _tap(tester, find.text(RushRoomScreen.stayLabel));
    expect(find.byType(RushRoomScreen), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Back'));
    await _tap(tester, find.byKey(RushRoomScreen.leaveKey));
    expect(find.byType(RushRoomScreen), findsNothing);
    expect(
      (await _rooms.watchRoom(room.code).first).status,
      RushRoomStatus.closed,
    );
  });

  testWidgets('a closed room says so', (tester) async {
    final room = await _hostRoom();
    await _rooms.leave(room.code);
    await _pump(tester, location: Routes.rushRoom(room.code));
    expect(find.text(RushRoomScreen.closedTitle), findsOneWidget);
    await _tap(tester, find.text(RushRoomScreen.backToPlayLabel));
    expect(find.byType(RushRoomScreen), findsNothing);
  });

  testWidgets('an unknown room offers a retry', (tester) async {
    await _pump(tester, location: Routes.rushRoom('NOPE2'));
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('a failed invite shows an alert', (tester) async {
    _rooms = _BrokenInvites(FakeConfig.instant, wait: _waits.call);
    final room = await _hostRoom();
    await _pump(tester, location: Routes.rushRoom(room.code));
    await _tap(tester, find.byKey(RushRoomScreen.inviteKey));
    await _tap(tester, find.byKey(const ValueKey('rush-invite-ara-dela-cruz')));
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(
      find.text(RushRoomScreen.failureOf(RushRoomAction.invite)),
      findsOneWidget,
    );
  });

  for (final (width, scale) in [(360.0, 1.0), (428.0, 1.0), (360.0, 1.3)]) {
    testWidgets('a full room fits $width at ×$scale', (tester) async {
      setTextScale(tester, scale);
      final room = await _hostRoom();
      for (final id in ['ara-dela-cruz', 'joshua-reyes', 'jomar-villanueva']) {
        await _rooms.invite(room.code, id);
      }
      await _rooms.addComputer(room.code, RushLevel.freshman);
      await _rooms.invite(room.code, 'eya-santos');
      await _pump(
        tester,
        location: Routes.rushRoom(room.code),
        size: Size(width, 800),
      );
      expect(find.text('Players (6 of 6)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(RushRoomScreen.fullNote),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text(RushRoomScreen.fullNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
