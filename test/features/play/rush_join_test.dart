import 'dart:async';
import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/rush_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/rush_room_controller.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_rush_rooms.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_join_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_code_scanner.dart';
import 'play_hub_test_helpers.dart';

/// Joining a Semester Rush room (D-36): the Play hub's "Semester Rush
/// rooms" with Ara's invite (Join, Decline, a join that fails), and the
/// join sheet (a typed code, the sample code, a link, the camera, a wrong
/// code).

/// Waits that never end: the people in the rooms stay as they are.
Future<void> _never(Duration delay) => Completer<void>().future;

class _ClosedRooms extends FakeRushRoomRepository {
  _ClosedRooms(super.config, {super.wait});

  @override
  Future<RushRoom> joinRoom(String code) =>
      Future.error(RepositoryException('Room $code started'));
}

late FakeRushRoomRepository _rooms;

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) => pumpPlayHub(
  tester,
  size: size,
  overrides: [
    rushRoomRepositoryProvider.overrideWithValue(_rooms),
    ...overrides,
  ],
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) =>
    _tap(tester, find.text(PlayHubRushRooms.joinWithCodeLabel));

Finder get _sheetJoin => find.descendant(
  of: find.byType(RushJoinSheet),
  matching: find.widgetWithText(AppButton, RushJoinSheet.joinLabel),
);

final _inviteCard = find.byKey(
  PlayHubRushRooms.inviteKeyOf(sampleRushInviteCode),
);

/// The room page for [code] is on top, with the student in a seat.
void _expectInRoom(WidgetTester tester, String code) {
  expect(location(tester), Routes.rushRoom(code));
  expect(find.byType(RushRoomScreen), findsOneWidget);
  expect(find.text(RushRoomScreen.joinLabel), findsNothing);
}

void main() {
  setUp(() {
    _rooms = FakeRushRoomRepository(
      FakeConfig.instant,
      wait: _never,
      random: Random(1),
    );
  });

  group('rushCodeOf', () {
    test('reads a typed code: trimmed, upper case, no spaces or dashes', () {
      expect(rushCodeOf(' qz7m4 '), 'QZ7M4');
      expect(rushCodeOf('QZ7-M4'), 'QZ7M4');
      expect(rushCodeOf('qz 7m4'), 'QZ7M4');
    });

    test("reads a room link's last part", () {
      expect(rushCodeOf('https://classmeet.app/rush/qz7m4'), 'QZ7M4');
      expect(rushCodeOf('classmeet://rush/HX4K9'), 'HX4K9');
    });

    test('an empty text has no code', () {
      expect(rushCodeOf('   '), isEmpty);
    });
  });

  testWidgets("the hub lists Ara's invite with the quiz and its length", (
    tester,
  ) async {
    await _pump(tester);
    await reveal(tester, _inviteCard);

    expect(find.text(PlayHubRushRooms.title), findsOneWidget);
    expect(find.text('Ara Dela Cruz invited you'), findsOneWidget);
    expect(
      find.text('Intro to Computing Quiz · Full · 12 rounds'),
      findsOneWidget,
    );
  });

  test('an invite to another game names the game, not a length', () {
    const invite = RushInvite(
      code: 'QB7K2',
      fromId: 'ara-dela-cruz',
      fromName: 'Ara Dela Cruz',
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
      game: RoomGame.quizBattle,
    );
    expect(
      PlayHubRushRooms.lineOf(invite),
      'Intro to Computing Quiz · Quiz Battle',
    );
  });

  testWidgets('Join takes a seat in the room and opens it', (tester) async {
    await _pump(tester);
    await _tap(
      tester,
      find.byKey(PlayHubRushRooms.joinKeyOf(sampleRushInviteCode)),
    );

    _expectInRoom(tester, sampleRushInviteCode);
    final room = await _rooms.watchRoom(sampleRushInviteCode).first;
    expect(room.me?.state, RushSeatState.joined);
    expect(await _rooms.fetchInvites(), isEmpty);

    // Back on the hub, the invite is gone.
    router(tester).pop();
    await tester.pumpAndSettle();
    expect(location(tester), Routes.play);
    expect(_inviteCard, findsNothing);
  });

  testWidgets('Decline drops the invite and stays on the hub', (tester) async {
    await _pump(tester);
    await _tap(
      tester,
      find.byKey(PlayHubRushRooms.declineKeyOf(sampleRushInviteCode)),
    );

    expect(_inviteCard, findsNothing);
    expect(location(tester), Routes.play);
    expect(await _rooms.fetchInvites(), isEmpty);
    expect(find.text(PlayHubRushRooms.title), findsOneWidget);
  });

  testWidgets('a join that fails says so and keeps the invite', (tester) async {
    _rooms = _ClosedRooms(FakeConfig.instant, wait: _never);
    await _pump(tester);
    await _tap(
      tester,
      find.byKey(PlayHubRushRooms.joinKeyOf(sampleRushInviteCode)),
    );

    expect(location(tester), Routes.play);
    expect(find.text(PlayHubRushRooms.joinFailedTitle), findsOneWidget);
    expect(find.text(PlayHubRushRooms.joinFailedBody), findsOneWidget);
    expect(_inviteCard, findsOneWidget);
  });

  testWidgets('with no invites the hub still offers Join with a code', (
    tester,
  ) async {
    _rooms = FakeRushRoomRepository(
      const FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero),
      wait: _never,
    );
    await _pump(tester);
    await reveal(tester, find.text(PlayHubRushRooms.joinWithCodeLabel));

    expect(find.text(PlayHubRushRooms.title), findsOneWidget);
    expect(find.text(PlayHubRushRooms.joinLabel), findsNothing);
  });

  group('the join sheet', () {
    testWidgets('Join waits for a code; the sample code joins its room', (
      tester,
    ) async {
      await _pump(tester);
      await _openSheet(tester);

      expect(find.text(RushJoinSheet.title), findsOneWidget);
      expect(find.text(RushJoinSheet.placeholder), findsOneWidget);
      expect(tester.widget<AppButton>(_sheetJoin).onPressed, isNull);

      await tester.tap(find.text(RushJoinSheet.sampleLabel));
      await tester.pump();
      expect(find.text(sampleRushRoomCode), findsOneWidget);
      expect(tester.widget<AppButton>(_sheetJoin).onPressed, isNotNull);

      await _tap(tester, _sheetJoin);
      expect(find.byType(RushJoinSheet), findsNothing);
      _expectInRoom(tester, sampleRushRoomCode);
      expect(find.text('Joshua Reyes'), findsOneWidget);
    });

    testWidgets('a typed link in lower case joins the room', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await tester.enterText(
        find.byType(TextField),
        'https://classmeet.app/rush/qz7m4',
      );
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      _expectInRoom(tester, sampleRushRoomCode);
    });

    testWidgets('a wrong code stays with an error, cleared by typing', (
      tester,
    ) async {
      await _pump(tester);
      await _openSheet(tester);
      await tester.enterText(find.byType(TextField), 'ZZZZZ');
      await tester.pump();
      await _tap(tester, _sheetJoin);

      expect(find.byType(RushJoinSheet), findsOneWidget);
      expect(find.text(RushJoinSheet.cantJoin), findsOneWidget);
      expect(location(tester), Routes.play);

      await tester.enterText(find.byType(TextField), 'ZZZZ');
      await tester.pump();
      expect(find.text(RushJoinSheet.cantJoin), findsNothing);
    });

    testWidgets('the close button leaves the hub as it was', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(RushJoinSheet), findsNothing);
      expect(location(tester), Routes.play);
    });

    testWidgets('on a phone the camera reads a room link and joins', (
      tester,
    ) async {
      final camera = FakeCodeScanner();
      await _pump(
        tester,
        overrides: [codeScannerProvider.overrideWithValue(camera)],
      );
      await _openSheet(tester);
      expect(fakePreview, findsOneWidget);
      expect(find.bySemanticsLabel(RushJoinSheet.cameraLabel), findsOneWidget);

      camera.read('https://classmeet.app/rush/QZ7M4');
      await tester.pumpAndSettle();

      _expectInRoom(tester, sampleRushRoomCode);
    });

    testWidgets('a camera that fails leaves the code field', (tester) async {
      final camera = FakeCodeScanner();
      await _pump(
        tester,
        overrides: [codeScannerProvider.overrideWithValue(camera)],
      );
      await _openSheet(tester);
      camera.fail();
      await tester.pumpAndSettle();

      expect(fakePreview, findsNothing);
      expect(find.text(RushJoinSheet.label), findsOneWidget);
    });
  });

  for (final size in const [Size(360, 740), Size(428, 926)]) {
    testWidgets('fits at ${size.width.toInt()}dp with text at 130%', (
      tester,
    ) async {
      setTextScale(tester, 1.3);
      await _pump(tester, size: size);
      await reveal(tester, _inviteCard);
      expect(tester.takeException(), isNull);

      await _openSheet(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(RushJoinSheet.title), findsOneWidget);
    });
  }
}
