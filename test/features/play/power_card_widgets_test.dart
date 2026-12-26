import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/game_guides.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The power-up cards, their pop-up and the games' guides (D-47).

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(428, 926),
  bool reduceMotion = false,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // No Rive file: the cards show their glyphs (see power_card_art_test).
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: reduceMotion),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
}

void main() {
  group('PowerCardView', () {
    testWidgets('a large card shows its kicker, name and line', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 260,
            child: PowerCardView(
              card: PowerCard.spell(PlayerSpell.shield),
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(find.text('Ready to cast · 2 charge'), findsOneWidget);
      expect(find.text('Shield'), findsOneWidget);
      expect(find.text(PlayerSpell.shield.description), findsOneWidget);
      await tester.tap(find.byType(PowerCardView));
      expect(taps, 1);
    });

    testWidgets('a small card shows its name only, and its footer', (
      tester,
    ) async {
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 104,
            child: PowerCardView(
              card: PowerCard.card(BattleCard.powerStrike, kicker: 'Offer'),
              size: PowerCardSize.small,
              footer: const Text('4 pts'),
            ),
          ),
        ),
      );
      expect(find.text('Power strike'), findsOneWidget);
      expect(find.text('Offer'), findsNothing);
      expect(find.text(BattleCard.powerStrike.effect), findsNothing);
      expect(find.text('4 pts'), findsOneWidget);
    });

    testWidgets('every card fits three across at 360', (tester) async {
      await _pump(
        tester,
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final row in [
                BattleCard.values.take(3),
                BattleCard.values.skip(3).take(3),
                BattleCard.values.skip(6),
              ])
                Row(
                  children: [
                    for (final c in row)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: PowerCardView(
                            card: PowerCard.card(c),
                            size: PowerCardSize.small,
                            footer: const Text('4 pts'),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        size: const Size(360, 800),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a strip shows the card in short and opens on tap', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      PowerCardStrip(
        card: PowerCard.enemy(EnemySpell.blind, BossFightEnemy.examWarden),
        onTap: () => taps++,
      ),
      size: const Size(360, 800),
    );
    expect(find.text('Exam Warden casts next'), findsOneWidget);
    expect(find.text('Blind'), findsOneWidget);
    await tester.tap(find.byType(PowerCardStrip));
    expect(taps, 1);
  });

  group('PowerCardPopup', () {
    testWidgets('deals the card face up and waits for Got it', (tester) async {
      var done = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.spell(PlayerSpell.heal),
          onDone: () => done++,
        ),
      );
      expect(find.text(PowerCardPopup.newHeading), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Heal'), findsOneWidget);
      expect(find.byKey(PowerCardPopup.actionKey), findsNothing);
      await tester.tap(find.byKey(PowerCardPopup.doneKey));
      expect(done, 1);
    });

    testWidgets("the other side's card warns, and an action can be offered", (
      tester,
    ) async {
      var acted = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.enemy(EnemySpell.armor, BossFightEnemy.fibSprite),
          onDone: () {},
          actionLabel: 'Cast now',
          onAction: () => acted++,
        ),
        reduceMotion: true,
      );
      await tester.pump();
      expect(find.text(PowerCardPopup.theirsHeading), findsOneWidget);
      await tester.tap(find.byKey(PowerCardPopup.actionKey));
      expect(acted, 1);
    });

    testWidgets('fits a short 360 screen', (tester) async {
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.rivalCard(BattleCard.reverse, 'Ara'),
          onDone: () {},
          actionLabel: 'Cast now',
          onAction: () {},
        ),
        size: const Size(360, 640),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('with a time it runs a bar down and closes by itself, once', (
      tester,
    ) async {
      var done = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.enemy(EnemySpell.armor, BossFightEnemy.fibSprite),
          onDone: () => done++,
          closeAfter: const Duration(seconds: 4),
        ),
      );
      expect(find.byKey(PowerCardPopup.timerKey), findsOneWidget);
      expect(find.text(PowerCardPopup.tapHint), findsNothing);
      double bar() => tester
          .widget<LinearProgressIndicator>(find.byKey(PowerCardPopup.timerKey))
          .value!;
      // Full while the card is dealt, then it runs down.
      await tester.pump(PowerCardPopup.duration ~/ 2);
      expect(bar(), 1);
      for (var i = 0; i < 10 && bar() == 1; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(bar(), lessThan(1));
      expect(bar(), greaterThan(0));
      expect(done, 0);
      await tester.pumpAndSettle();
      expect(done, 1);
      // Got it after the time is up does not close it twice.
      await tester.tap(find.byKey(PowerCardPopup.doneKey));
      expect(done, 1);
    });

    testWidgets('with less motion the bar starts at once', (tester) async {
      var done = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.enemy(EnemySpell.armor, BossFightEnemy.fibSprite),
          onDone: () => done++,
          closeAfter: const Duration(seconds: 4),
        ),
        reduceMotion: true,
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(PowerCardPopup.duration);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(PowerCardPopup.timerKey),
            )
            .value,
        lessThan(1),
      );
      await tester.pumpAndSettle();
      expect(done, 1);
    });

    testWidgets('tap to close: anywhere closes it, buttons do their own', (
      tester,
    ) async {
      var done = 0;
      var acted = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.spell(PlayerSpell.shield),
          onDone: () => done++,
          actionLabel: 'Cast now',
          onAction: () => acted++,
          tapToClose: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(PowerCardPopup.tapHint), findsOneWidget);
      expect(find.byKey(PowerCardPopup.timerKey), findsNothing);
      await tester.tap(find.byKey(PowerCardPopup.actionKey));
      expect((acted, done), (1, 0));
      await tester.tapAt(const Offset(20, 40));
      expect(done, 1);
      await tester.tapAt(const Offset(20, 40));
      expect(done, 1, reason: 'closes once');
    });

    testWidgets('without tap to close a tap outside does nothing', (
      tester,
    ) async {
      var done = 0;
      await _pump(
        tester,
        PowerCardPopup(
          card: PowerCard.spell(PlayerSpell.heal),
          onDone: () => done++,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 40));
      expect(done, 0);
    });
  });

  group('GameGuideView', () {
    for (final guide in GameGuide.values) {
      testWidgets('${guide.name}: Next walks the pages, then plays', (
        tester,
      ) async {
        var done = 0;
        await _pump(
          tester,
          GameGuideView(guide: guide, onDone: () => done++),
          size: const Size(360, 640),
        );
        for (final page in guide.pages) {
          expect(find.text(page.title), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(GameGuideView.nextKey));
          await tester.pumpAndSettle();
        }
        expect(done, 1);
        expect(find.text(GameGuideView.doneLabel), findsOneWidget);
      });
    }

    testWidgets('Skip ends it at once', (tester) async {
      var done = 0;
      await _pump(
        tester,
        GameGuideView(guide: GameGuide.bossFight, onDone: () => done++),
      );
      await tester.tap(find.byKey(GameGuideView.skipKey));
      expect(done, 1);
    });
  });
}
