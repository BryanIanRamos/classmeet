import 'package:classmeet/app.dart';
import 'package:classmeet/core/dev/dev_catalog.dart';
import 'package:classmeet/core/dev/frames.dart';
import 'package:classmeet/core/dev/token_gallery.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_map.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_board.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_question_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ProviderContainer> pumpCatalog(
  WidgetTester tester, {
  double width = 428,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      // A match's walks would outlive the tree (the container goes after).
      semesterRushPaceProvider.overrideWithValue(RushPace.off),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ClassMeetApp(),
    ),
  );
  await tester.pumpAndSettle();
  container.read(routerProvider).go('/dev');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  for (final width in [360.0, 428.0]) {
    testWidgets('lists every frame and gap without overflow at $width', (
      tester,
    ) async {
      // A tall view builds the whole lazy list at once.
      await pumpCatalog(tester, width: width, height: 12000);
      expect(find.byType(DevCatalog), findsOneWidget);
      expect(find.text('Tokens'), findsOneWidget);
      for (final frame in devFrames) {
        expect(
          find.text('${frame.number}  ${frame.title}'),
          findsOneWidget,
          reason: frame.number,
        );
      }
      for (final (number, title, _) in DevCatalog.v2Frames) {
        expect(find.text('$number  $title'), findsOneWidget, reason: number);
      }
      for (final (frames, title, _) in DevCatalog.v2RunStates) {
        expect(find.text('$frames  $title'), findsOneWidget, reason: frames);
      }
      for (final (title, _) in DevCatalog.extras) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tapping a row opens that location', (tester) async {
    await pumpCatalog(tester);
    await tester.tap(find.text('Tokens'));
    await tester.pumpAndSettle();
    expect(find.byType(TokenGallery), findsOneWidget);
  });

  testWidgets('a v2 row opens its frame: AQ1 after the start', (tester) async {
    await pumpCatalog(tester);
    final row = find.text('AQ1  Assigned quiz demo');
    await tester.scrollUntilVisible(
      row,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Sample question 1 of 2'), findsOneWidget);
  });

  testWidgets('a Boss Fight extra opens its path: 2 questions, 3 stops', (
    tester,
  ) async {
    await pumpCatalog(tester);
    final row = find.text(
      'Boss Fight: 2 questions, Fib Sprite skipped, fewest hearts',
    );
    await tester.scrollUntilVisible(
      row,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(BossFightScreen), findsOneWidget);
    expect(find.byKey(BossFightMap.stopKey(2)), findsOneWidget);
    expect(find.byKey(BossFightMap.stopKey(3)), findsNothing);
    expect(find.text('Fib Sprite'), findsNothing);
  });

  testWidgets('a Semester Rush extra opens a full match of 6', (tester) async {
    await pumpCatalog(tester);
    final row = find.text(
      'Semester Rush: full match, 5 classmates of each level',
    );
    await tester.scrollUntilVisible(
      row,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    final screen = tester.widget<SemesterRushScreen>(
      find.byType(SemesterRushScreen),
    );
    expect(screen.setup.length, RushLength.full);
    expect(screen.setup.classmates, [
      RushLevel.freshman,
      RushLevel.sophomore,
      RushLevel.senior,
      RushLevel.sophomore,
      RushLevel.senior,
    ]);
    // The board, or a classmate's first question to answer along.
    expect(
      find.byType(RushBoardView).evaluate().length +
          find.byType(RushQuestionView).evaluate().length,
      1,
    );
    // The players' owls (D-44) load with the fakes' latency.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a frame row pushes its host screen', (tester) async {
    await pumpCatalog(tester);
    await tester.scrollUntilVisible(
      find.text('3.1  Sign up'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('3.1  Sign up'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
  });
}
