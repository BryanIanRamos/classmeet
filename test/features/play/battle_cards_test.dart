import 'dart:math';

import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cards of a Quiz Battle (D-40): the path of stops, offers, what a
/// side can play, how a hit lands, and the friend's stand-in choices.
void main() {
  group('the path', () {
    test('a stop, 3 questions, a stop, 2, a stop, then 1 each', () {
      final stops = [
        for (var q = 1; q <= 10; q++)
          if (BattleCardRules.stopBefore(q)) q,
      ];
      expect(stops, [1, 4, 6, 7, 8, 9, 10]);
    });

    test('stops are numbered from 1', () {
      expect(BattleCardRules.stopNoBefore(1), 1);
      expect(BattleCardRules.stopNoBefore(4), 2);
      expect(BattleCardRules.stopNoBefore(6), 3);
      expect(BattleCardRules.stopNoBefore(9), 6);
    });
  });

  test('a paid stop offers three different cards', () {
    for (var seed = 0; seed < 20; seed++) {
      final offers = BattleCardRules.offersOf(Random(seed));
      expect(offers, hasLength(BattleCardRules.offers));
      expect(offers.toSet(), hasLength(BattleCardRules.offers));
    }
  });

  test('cards travel by name', () {
    for (final card in BattleCard.values) {
      expect(BattleCard.named(card.name), card);
    }
    expect(BattleCard.named('nope'), isNull);
    expect(BattleCard.named(null), isNull);
  });

  test('a card that would do nothing now can not be played', () {
    const side = BattleSide();
    const other = BattleSide();
    expect(side.canPlay(BattleCard.heal, other), isFalse, reason: 'full');
    expect(side.copyWith(hearts: 7).canPlay(BattleCard.heal, other), isTrue);
    expect(
      side.copyWith(shield: true).canPlay(BattleCard.shield, other),
      isFalse,
    );
    expect(
      side.canPlay(BattleCard.freeze, other.copyWith(frozen: true)),
      isFalse,
    );
    expect(side.canPlay(BattleCard.strike, other), isTrue);
  });

  test('playing a card takes one like it out of the hand', () {
    const side = BattleSide(
      hand: [BattleCard.shield, BattleCard.strike, BattleCard.shield],
    );
    final after = side.without(BattleCard.shield);
    expect(after.hand, [BattleCard.strike, BattleCard.shield]);
    expect(after.played, 1);
    expect(side.copyWith(hand: List.filled(3, BattleCard.hint)).handFull, true);
  });

  group('a hit', () {
    test('lands on the target', () {
      final (a, t, hit) = BattleHit.land(
        attacker: const BattleSide(),
        target: const BattleSide(),
        byMe: true,
        hearts: 2,
      );
      expect((a.hearts, t.hearts), (8, 6));
      expect((hit.onMe, hit.hearts, hit.blocked), (false, 2, false));
    });

    test('a Shield blocks it once', () {
      final (_, t, hit) = BattleHit.land(
        attacker: const BattleSide(),
        target: const BattleSide(shield: true),
        byMe: false,
        hearts: 1,
      );
      expect(t.hearts, 8);
      expect(t.shield, isFalse);
      expect((hit.onMe, hit.blocked, hit.hearts), (true, true, 0));
    });

    test('a Reverse sends it back; it is not sent back again', () {
      final (a, t, hit) = BattleHit.land(
        attacker: const BattleSide(reverse: true),
        target: const BattleSide(reverse: true),
        byMe: true,
        hearts: 1,
      );
      expect(a.hearts, 7, reason: 'back on the attacker');
      expect(a.reverse, isTrue, reason: "the attacker's Reverse stays");
      expect(t.hearts, 8);
      expect(t.reverse, isFalse);
      expect((hit.byMe, hit.onMe, hit.returned), (true, true, true));
    });

    test("Reverse comes before the target's own Shield", () {
      final (a, t, hit) = BattleHit.land(
        attacker: const BattleSide(shield: true),
        target: const BattleSide(reverse: true, shield: true),
        byMe: true,
        hearts: 1,
      );
      expect(t.shield, isTrue, reason: 'kept for later');
      expect(a.shield, isFalse, reason: "the attacker's Shield blocks it");
      expect(a.hearts, 8);
      expect((hit.returned, hit.blocked), (true, true));
    });

    test('never takes more hearts than are left', () {
      final (_, t, hit) = BattleHit.land(
        attacker: const BattleSide(),
        target: const BattleSide(hearts: 1),
        byMe: true,
        hearts: 2,
      );
      expect((t.hearts, hit.hearts), (0, 1));
    });
  });

  group('the stand-in friend', () {
    test('takes one free card and plays it', () {
      final (buys, play) = BattleCardBot.choose(
        side: const BattleSide(),
        other: const BattleSide(),
        offers: BattleCardRules.freeCards,
        free: true,
      );
      expect(buys, [BattleCard.shield]);
      expect(play, BattleCard.shield);
    });

    test('buys only what it can afford, into a hand with room', () {
      var (buys, _) = BattleCardBot.choose(
        side: const BattleSide(points: 3),
        other: const BattleSide(),
        offers: const [BattleCard.strike, BattleCard.heal, BattleCard.hint],
        free: false,
      );
      expect(buys, [BattleCard.heal], reason: 'a Strike costs 4');
      (buys, _) = BattleCardBot.choose(
        side: const BattleSide(
          points: 9,
          hand: [BattleCard.hint, BattleCard.hint, BattleCard.hint],
        ),
        other: const BattleSide(),
        offers: const [BattleCard.strike],
        free: false,
      );
      expect(buys, isEmpty);
    });
  });
}
