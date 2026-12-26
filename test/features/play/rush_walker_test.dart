import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A token walking the Semester Rush board: space by space with a count,
/// a Shortcut's arc, and at once with animations turned off.

const _hop = Duration(milliseconds: 300);

RushMatch _matchWithYouOn(int position) => RushMatch(
  players: [
    RushPlayer(id: RushState.you, name: 'You', position: position),
    const RushPlayer(id: 'classmate-0', name: 'Cy', level: RushLevel.freshman),
  ],
  length: RushLength.quick,
  board: RushBoard(),
);

RushWalk _walk(List<int> path, {RushWalkKind kind = RushWalkKind.right}) =>
    RushWalk(
      serial: 1,
      playerId: RushState.you,
      from: RushBoard.enrollmentIndex,
      path: path,
      kind: kind,
    );

Future<void> _pump(
  WidgetTester tester,
  RushWalk walk,
  Duration time, {
  bool animationsOff = false,
}) async {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: animationsOff),
          child: Scaffold(
            body: RushBoardView(
              match: _matchWithYouOn(walk.to),
              walk: walk,
              walkTime: time,
              center: const SizedBox(),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder get _walker => find.descendant(
  of: find.byType(RushWalker),
  matching: find.byType(RushToken),
);

Offset _spaceCentre(WidgetTester tester, int index) =>
    tester.getCenter(find.byKey(RushBoardView.cellKey(index)));

String? _count(WidgetTester tester) {
  final count = find.descendant(
    of: find.byKey(RushWalker.countKey),
    matching: find.byType(Text),
  );
  if (count.evaluate().isEmpty) return null;
  return tester.widget<Text>(count).data;
}

void _expectNear(Offset actual, Offset expected) {
  expect(actual.dx, closeTo(expected.dx, 0.5));
  expect(actual.dy, closeTo(expected.dy, 0.5));
}

void main() {
  testWidgets('the token hops space by space, counting each landing', (
    tester,
  ) async {
    await _pump(tester, _walk([1, 2, 3]), _hop * 3);
    // Only the walker: the token is not yet on its stop.
    expect(
      find.descendant(
        of: find.byKey(RushBoardView.cellKey(3)),
        matching: find.byType(RushToken),
      ),
      findsNothing,
    );
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, 0));
    expect(_count(tester), isNull);
    expect(tester.getSize(_walker).width, RushWalker.tokenSize);

    await tester.pump(_hop);
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, 1));
    expect(_count(tester), '1');

    await tester.pump(_hop);
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, 2));
    expect(_count(tester), '2');

    await tester.pumpAndSettle();
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, 3));
    expect(_count(tester), '3');
  });

  testWidgets('mid-hop the token is lifted between two spaces', (tester) async {
    await _pump(tester, _walk([1, 2]), _hop * 2);
    await tester.pump(_hop ~/ 2);
    final at = tester.getCenter(_walker);
    final from = _spaceCentre(tester, 0);
    final to = _spaceCentre(tester, 1);
    expect(at.dx, closeTo((from.dx + to.dx) / 2, 0.5));
    expect(at.dy, lessThan(from.dy - 1));
    await tester.pumpAndSettle();
  });

  testWidgets('a Shortcut jumps in one high arc, with no count', (
    tester,
  ) async {
    final hall = RushBoard.nextExamHall(RushBoard.enrollmentIndex);
    await _pump(
      tester,
      _walk([hall], kind: RushWalkKind.shortcut),
      const Duration(milliseconds: 800),
    );
    await tester.pump(const Duration(milliseconds: 400));
    final straight = Offset.lerp(
      _spaceCentre(tester, 0),
      _spaceCentre(tester, hall),
      0.5,
    )!;
    expect(tester.getCenter(_walker).dy, lessThan(straight.dy - 20));
    expect(_count(tester), isNull);
    await tester.pumpAndSettle();
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, hall));
    expect(_count(tester), isNull);
  });

  testWidgets('with animations turned off it is on its stop at once', (
    tester,
  ) async {
    await _pump(tester, _walk([1, 2, 3]), _hop * 3, animationsOff: true);
    _expectNear(tester.getCenter(_walker), _spaceCentre(tester, 3));
    expect(_count(tester), '3');
  });

  testWidgets('with no walk every token stands on its space', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
        retry: (_, _) => null,
        child: MaterialApp(
          home: Scaffold(
            body: RushBoardView(
              match: _matchWithYouOn(3),
              center: const SizedBox(),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(RushWalker), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(RushBoardView.cellKey(3)),
        matching: find.byType(RushToken),
      ),
      findsOneWidget,
    );
  });
}
