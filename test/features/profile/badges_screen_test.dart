import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/features/profile/presentation/screens/badges_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Badges (GAP-73): earned and still to earn, how, and the owl unlocks.

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(tester, config: config, size: size, location: Routes.badges);
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

void main() {
  test('each badge unlocks its owl pieces', () {
    expect(BadgesScreen.piecesOf('badge-exam-ready'), [OwlFeathers.gold]);
    expect(BadgesScreen.piecesOf('badge-helper'), [OwlAccent.talon]);
    expect(BadgesScreen.piecesOf('badge-mistake-fixer'), [
      OwlGlasses.starShades,
    ]);
    expect(BadgesScreen.piecesOf('badge-comeback'), [OwlNeckwear.medal]);
    expect(BadgesScreen.piecesOf('nope'), isEmpty);
    expect(
      BadgesScreen.unlocksOf([OwlFeathers.gold]),
      'Unlocks Gold feathers for your owl',
    );
  });

  testWidgets('the count, earned and still to earn', (tester) async {
    await _open(tester);
    expect(find.text(BadgesScreen.title), findsOneWidget);
    expect(find.text(BadgesScreen.earnedOf(3, 4)), findsOneWidget);
    expect(find.text(BadgesScreen.earnedTitle), findsOneWidget);
    expect(find.text('Comeback'), findsOneWidget);
    expect(
      find.text('Score 20 points higher on a quiz retake.'),
      findsOneWidget,
    );
    await _show(
      tester,
      find.byKey(BadgesScreen.cardKeyOf('badge-mistake-fixer')),
    );
    expect(find.text(BadgesScreen.toEarnTitle), findsOneWidget);
    expect(
      find.text(BadgesScreen.unlocksOf([OwlGlasses.starShades])),
      findsOneWidget,
    );
  });

  testWidgets('empty: no badges yet', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.empty,
        latency: Duration.zero,
      ),
    );
    expect(find.text(BadgesScreen.emptyTitle), findsOneWidget);
  });

  testWidgets('error: a retryable error state', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('back goes to the page underneath', (tester) async {
    await _open(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(BadgesScreen), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(428, 926)]) {
    testWidgets('no overflow at ${size.width}, text 1.3', (tester) async {
      setTextScale(tester, 1.3);
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
      await _show(
        tester,
        find.byKey(BadgesScreen.cardKeyOf('badge-mistake-fixer')),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
