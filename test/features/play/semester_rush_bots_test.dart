import 'dart:math';

import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_bots.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// How computer classmates play Semester Rush (D-34).

const _me = RushPlayer(id: 'me', name: 'Mika', level: RushLevel.sophomore);
const _ana = RushPlayer(id: 'ana', name: 'Ana');
const _cy = RushPlayer(id: 'cy', name: 'Cy', level: RushLevel.freshman);

RushMatch _match(List<RushPlayer> players, {int round = 1}) => RushMatch(
  players: players,
  length: RushLength.full,
  board: RushBoard(),
  round: round,
);

const _all = {...RushDifficulty.values};

void main() {
  group('answers', () {
    test('right about as often as the level says', () {
      final random = Random(7);
      var rights = 0;
      for (var i = 0; i < 2000; i++) {
        final (right, _) = RushBots.answer(
          RushLevel.sophomore,
          RushDifficulty.medium,
          random,
        );
        if (right) rights++;
      }
      expect(rights / 2000, closeTo(0.70, 0.04));
    });

    test('takes 3 to 12 seconds, always inside the timer', () {
      final random = Random(3);
      for (var i = 0; i < 300; i++) {
        final (_, easy) = RushBots.answer(
          RushLevel.senior,
          RushDifficulty.easy,
          random,
        );
        expect(easy.inSeconds, inInclusiveRange(3, 12));
        final (_, pop) = RushBots.answer(
          RushLevel.senior,
          RushDifficulty.medium,
          random,
          seconds: RushRules.popQuizSeconds,
        );
        expect(pop.inSeconds, inInclusiveRange(3, 9));
      }
    });
  });

  group('difficulty', () {
    test('Easy when alone in the lead', () {
      final m = _match([_me.copyWith(credits: 2), _ana, _cy]);
      expect(RushBots.difficulty(m, 'me', _all), RushDifficulty.easy);
    });

    test('Hard in the bottom half', () {
      final m = _match([
        _me,
        _ana.copyWith(credits: 1),
        _cy.copyWith(credits: 1),
      ]);
      expect(RushBots.difficulty(m, 'me', _all), RushDifficulty.hard);
    });

    test('Medium in between, and the nearest the quiz allows', () {
      final m = _match([
        _me.copyWith(credits: 1),
        _ana.copyWith(credits: 1),
        _cy,
      ]);
      expect(RushBots.difficulty(m, 'me', _all), RushDifficulty.medium);
      final behind = _match([_me, _ana.copyWith(credits: 1)]);
      expect(
        RushBots.difficulty(behind, 'me', {
          RushDifficulty.easy,
          RushDifficulty.medium,
        }),
        RushDifficulty.medium,
      );
    });
  });

  group('items', () {
    test('an Extra die is used first', () {
      final m = _match([
        _me.copyWith(items: [RushItem.swap, RushItem.extraDie]),
        _ana,
      ]);
      expect(RushBots.item(m), (RushItem.extraDie, null));
    });

    test('a Swap with the rival nearer an Exam Hall', () {
      final m = _match([
        _me.copyWith(position: 5, items: [RushItem.swap]),
        _ana.copyWith(position: 9),
        _cy.copyWith(position: 12),
      ]);
      expect(RushBots.item(m), (RushItem.swap, 'ana'));
      final near = _match([
        _me.copyWith(position: 3, items: [RushItem.swap]),
        _ana.copyWith(position: 6),
      ]);
      expect(RushBots.item(near), isNull);
    });

    test('a Trap on a space worth stopping on, not on Study', () {
      final onExam = _match([
        _me.copyWith(position: 4, items: [RushItem.trap]),
        _ana,
      ]);
      expect(RushBots.item(onExam), (RushItem.trap, null));
      final onStudy = _match([
        _me.copyWith(position: 1, items: [RushItem.trap]),
        _ana,
      ]);
      expect(RushBots.item(onStudy), isNull);
    });

    test('Notes on multiple choice and typed questions only', () {
      final m = _match([
        _me.copyWith(items: [RushItem.notes]),
        _ana,
      ]);
      expect(RushBots.usesNotes(m, RushDifficulty.medium), isTrue);
      expect(RushBots.usesNotes(m, RushDifficulty.easy), isFalse);
    });
  });

  group('Canteen', () {
    test('a Credit first, then a Shield, Notes and an Extra die', () {
      final m = RushBots.shop(_match([_me.copyWith(merits: 40), _ana]), 'me');
      final me = m.player('me');
      expect(me.credits, 1);
      expect(me.items, [RushItem.shield, RushItem.notes, RushItem.extraDie]);
      expect(me.merits, 40 - 20 - 4 - 4 - 6);
    });

    test('no second Shield, and nothing it cannot pay for', () {
      final m = RushBots.shop(
        _match([
          _me.copyWith(merits: 5, items: [RushItem.shield]),
          _ana,
        ]),
        'me',
      );
      expect(m.player('me').items, [RushItem.shield, RushItem.notes]);
      expect(m.player('me').merits, 1);
    });
  });

  group('picks', () {
    test('Duels the Bounty holder, else the best placed rival', () {
      final m = _match([
        _me,
        _ana.copyWith(credits: 1),
        _cy.copyWith(credits: 3),
      ], round: 3);
      expect(RushBots.duelRival(m, 'me'), 'cy');
      final early = _match([_me, _ana.copyWith(merits: 9), _cy]);
      expect(RushBots.duelRival(early, 'me'), 'ana');
    });

    test('studies with the worst placed rival', () {
      final m = _match([
        _me,
        _ana.copyWith(credits: 1),
        _cy.copyWith(credits: 3),
      ]);
      expect(RushBots.groupPartner(m, 'me'), 'ana');
    });
  });
}
