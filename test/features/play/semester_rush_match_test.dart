import 'dart:math';

import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_match.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rules engine of Semester Rush (D-34): the board, the score and the
/// turns, without questions or screens.

const _ana = RushPlayer(id: 'ana', name: 'Ana');
const _ben = RushPlayer(id: 'ben', name: 'Ben', level: RushLevel.senior);
const _cy = RushPlayer(id: 'cy', name: 'Cy', level: RushLevel.freshman);

/// A match in this turn order (no shuffle), Ana first.
RushMatch _match({
  List<RushPlayer> players = const [_ana, _ben, _cy],
  RushLength length = RushLength.full,
  int round = 1,
  int turn = 0,
  Map<int, String> traps = const {},
  List<RushEventCard> events = const [],
}) => RushMatch(
  players: players,
  length: length,
  board: RushBoard(),
  round: round,
  turn: turn,
  traps: traps,
  events: events,
);

RushPlayer _at(RushPlayer p, int position) => p.copyWith(position: position);

List<RushNoteKind> _kinds(RushMatch m) => [for (final n in m.log) n.kind];

void main() {
  group('board', () {
    test('24 spaces: each kind as many times as the rules say', () {
      final counts = <RushSpace, int>{};
      for (final s in RushBoard.spaces) {
        counts[s] = (counts[s] ?? 0) + 1;
      }
      expect(RushBoard.length, 24);
      expect(counts, {
        RushSpace.enrollment: 1,
        RushSpace.study: 9,
        RushSpace.popQuiz: 2,
        RushSpace.examHall: 4,
        RushSpace.event: 2,
        RushSpace.duel: 2,
        RushSpace.groupStudy: 2,
        RushSpace.shortcut: 1,
        RushSpace.canteen: 1,
      });
      expect(RushBoard.spaceAt(0), RushSpace.enrollment);
      expect(RushBoard.canteenIndex, 12);
    });

    test('one Exam Hall in each zone', () {
      for (var z = 0; z < 4; z++) {
        final zone = RushBoard.spaces.sublist(z * 6, z * 6 + 6);
        expect(zone.where((s) => s == RushSpace.examHall), hasLength(1));
      }
    });

    test('zones are campus areas when the quiz has one category', () {
      final board = RushBoard(categories: ['Intro', 'Intro']);
      expect([for (final z in board.zones) z.name], RushBoard.areas);
      expect(board.zones.every((z) => z.category == null), isTrue);
      expect(board.zoneAt(0).name, 'Library');
      expect(board.zoneAt(23).name, 'Quad');
    });

    test('zones take the categories in turn when there are several', () {
      final board = RushBoard(categories: ['Bits', 'Bytes', 'Bits']);
      expect(
        [for (final z in board.zones) z.category],
        ['Bits', 'Bytes', 'Bits', 'Bytes'],
      );
      expect(board.zoneAt(7).name, 'Bytes');
    });

    test('moving wraps around the loop, forward and back', () {
      expect(RushBoard.advance(23, 2), 1);
      expect(RushBoard.advance(1, -2), 23);
      expect(RushBoard.path(22, 3), [23, 0, 1]);
    });

    test('the next Exam Hall is ahead, round the loop if need be', () {
      expect(RushBoard.nextExamHall(11), 16);
      expect(RushBoard.nextExamHall(22), 4);
      expect(RushBoard.nextExamHall(4), 10);
    });
  });

  group('rules', () {
    test('Finals week is the last rounds of each length', () {
      expect(
        [for (var r = 1; r <= 12; r++) RushLength.full.isFinals(r)],
        [for (var r = 1; r <= 12; r++) r >= 10],
      );
      expect(
        [for (var r = 1; r <= 8; r++) RushLength.quick.isFinals(r)],
        [for (var r = 1; r <= 8; r++) r >= 7],
      );
    });

    test('a harder die pays more Merits', () {
      expect([for (final d in RushDifficulty.values) d.dieSides], [4, 6, 8]);
      expect([for (final d in RushDifficulty.values) d.merits], [1, 2, 3]);
    });

    test('computer classmates answer easy questions more often', () {
      const level = RushLevel.sophomore;
      expect(level.accuracyAt(RushDifficulty.easy), closeTo(0.75, 1e-9));
      expect(level.accuracyAt(RushDifficulty.hard), closeTo(0.60, 1e-9));
      expect(
        RushLevel.senior.accuracyAt(RushDifficulty.easy),
        closeTo(0.90, 1e-9),
      );
    });
  });

  group('start', () {
    test('everyone on Enrollment with the starting Merits, order shuffled', () {
      final m = RushMatch.start(
        players: const [_ana, _ben, _cy],
        length: RushLength.quick,
        random: Random(1),
      );
      expect(m.players.map((p) => p.id).toSet(), {'ana', 'ben', 'cy'});
      expect(m.players.every((p) => p.position == 0), isTrue);
      expect(m.players.every((p) => p.merits == 5 && p.credits == 0), isTrue);
      expect(m.round, 1);
      expect(m.events.toSet(), RushEventCard.values.toSet());
    });

    test('2 to 6 players', () {
      expect(
        () => RushMatch.start(
          players: const [_ana],
          length: RushLength.quick,
          random: Random(1),
        ),
        throwsArgumentError,
      );
      expect(
        () => RushMatch.start(
          players: [
            for (var i = 0; i < 7; i++) RushPlayer(id: '$i', name: '$i'),
          ],
          length: RushLength.quick,
          random: Random(1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('moving', () {
    test('passing Enrollment pays the allowance', () {
      final m = _match(players: [_at(_ana, 22), _ben]).move(4);
      expect(m.active.position, 2);
      expect(m.active.merits, 5 + RushRules.allowance);
      expect(_kinds(m), [RushNoteKind.allowance]);
    });

    test('stopping on Enrollment pays it too', () {
      final m = _match(players: [_at(_ana, 21), _ben]).move(3);
      expect(m.active.position, 0);
      expect(m.active.merits, 8);
    });

    test('passing the Canteen opens it after the space', () {
      final m = _match(players: [_at(_ana, 10), _ben]).move(4);
      expect(m.passedCanteen, isTrue);
      expect(_match().move(3).passedCanteen, isFalse);
    });

    test('a rival who stops on a Trap pays its owner', () {
      final m = _match(players: [_ana, _ben], traps: const {3: 'ben'}).move(3);
      expect(m.player('ana').merits, 1);
      expect(m.player('ben').merits, 9);
      expect(m.traps, isEmpty);
      expect(m.log.last.kind, RushNoteKind.trapSprung);
      expect(m.log.last.amount, 4);
    });

    test('a Trap takes only the Merits the rival has', () {
      final m = _match(
        players: [_ana.copyWith(merits: 1), _ben],
        traps: const {3: 'ben'},
      ).move(3);
      expect(m.player('ana').merits, 0);
      expect(m.player('ben').merits, 6);
    });

    test('a Shield blocks a Trap and both are gone', () {
      final m = _match(
        players: [
          _ana.copyWith(items: [RushItem.shield]),
          _ben,
        ],
        traps: const {3: 'ben'},
      ).move(3);
      expect(m.player('ana').merits, 5);
      expect(m.player('ana').items, isEmpty);
      expect(m.traps, isEmpty);
      expect(_kinds(m), [RushNoteKind.shieldUsed]);
    });

    test("the owner's own Trap does nothing to them", () {
      final m = _match(traps: const {3: 'ana'}).move(3);
      expect(m.active.merits, 5);
      expect(m.traps, {3: 'ana'});
    });

    test('a jump passes nothing', () {
      final m = _match(players: [_at(_ana, 11), _ben]).jump(16);
      expect(m.active.position, 16);
      expect(m.passedCanteen, isFalse);
    });
  });

  group('Canteen and items', () {
    test('buying takes Merits and a slot', () {
      final m = _match(
        players: [_ana.copyWith(merits: 10), _ben],
      ).buy('ana', RushItem.notes);
      expect(m.active.merits, 6);
      expect(m.active.items, [RushItem.notes]);
    });

    test('no buying without the Merits or a free slot', () {
      final m = _match();
      expect(m.canBuy('ana', RushItem.swap), isFalse);
      final full = _match(
        players: [
          _ana.copyWith(
            merits: 50,
            items: [RushItem.notes, RushItem.notes, RushItem.shield],
          ),
          _ben,
        ],
      );
      expect(full.canBuy('ana', RushItem.notes), isFalse);
      expect(() => full.buy('ana', RushItem.notes), throwsStateError);
    });

    test('one Credit per visit for 20 Merits', () {
      var m = _match(players: [_ana.copyWith(merits: 45), _ben]);
      expect(m.canBuyCredit('ana'), isTrue);
      m = m.buyCredit('ana');
      expect(m.active.credits, 1);
      expect(m.active.merits, 25);
      expect(m.canBuyCredit('ana'), isFalse);
      expect(_match().canBuyCredit('ana'), isFalse);
    });

    test('one item per turn; a Shield is never used by hand', () {
      final m = _match(
        players: [
          _ana.copyWith(items: [RushItem.notes, RushItem.extraDie]),
          _ben,
        ],
      );
      expect(m.canUse(RushItem.shield), isFalse);
      final used = m.use(RushItem.notes);
      expect(used.turnItem, RushItem.notes);
      expect(used.active.items, [RushItem.extraDie]);
      expect(used.canUse(RushItem.extraDie), isFalse);
      expect(used.nextTurn(Random(1)).turnItem, isNull);
    });

    test('a Trap is set on the space the player stands on', () {
      final m = _match(
        players: [
          _at(_ana, 5).copyWith(items: [RushItem.trap, RushItem.trap]),
          _ben,
        ],
      ).use(RushItem.trap);
      expect(m.traps, {5: 'ana'});
      expect(_kinds(m), [RushNoteKind.itemUsed, RushNoteKind.trapSet]);
      expect(
        _match(
          players: [
            _at(_ana, 5).copyWith(items: [RushItem.trap]),
            _ben,
          ],
          traps: const {5: 'ben'},
        ).canUse(RushItem.trap),
        isFalse,
      );
    });

    test('a Swap trades places with a rival', () {
      final m = _match(
        players: [
          _at(_ana, 2).copyWith(items: [RushItem.swap]),
          _at(_ben, 19),
        ],
      );
      expect(() => m.use(RushItem.swap), throwsArgumentError);
      final swapped = m.use(RushItem.swap, target: 'ben');
      expect(swapped.player('ana').position, 19);
      expect(swapped.player('ben').position, 2);
    });
  });

  group('spaces', () {
    test('Exam Hall: a Credit per right answer, two in Finals week', () {
      expect(_match().examHall('ana', 2).active.credits, 2);
      expect(_match(round: 10).examHall('ana', 2).active.credits, 4);
      expect(_match().examHall('ana', 0).active.credits, 0);
    });

    test('Duel: more right answers takes a Credit', () {
      final m = _match(players: [_ana, _ben.copyWith(credits: 2)]).duel(
        'ana',
        'ben',
        aRights: 2,
        bRights: 1,
        aTime: const Duration(seconds: 30),
        bTime: const Duration(seconds: 5),
      );
      expect(m.player('ana').credits, 1);
      expect(m.player('ben').credits, 1);
      expect(m.player('ana').duelsWon, 1);
    });

    test('Duel: a tie goes to the quicker, all equal is a draw', () {
      final base = _match(players: [_ana.copyWith(credits: 1), _ben]);
      final quick = base.duel(
        'ana',
        'ben',
        aRights: 2,
        bRights: 2,
        aTime: const Duration(seconds: 9),
        bTime: const Duration(seconds: 8),
      );
      expect(quick.player('ben').credits, 1);
      final draw = base.duel(
        'ana',
        'ben',
        aRights: 1,
        bRights: 1,
        aTime: const Duration(seconds: 8),
        bTime: const Duration(seconds: 8),
      );
      expect(draw.player('ana').credits, 1);
      expect(draw.log.last.kind, RushNoteKind.duelDraw);
    });

    test('Duel: the stake grows in Finals week and on the Bounty', () {
      final rich = [_ana, _ben.copyWith(credits: 5), _cy];
      expect(_match(players: rich).duelStake('ben'), 1);
      expect(_match(players: rich, round: 3).duelStake('ben'), 2);
      expect(_match(players: rich, round: 10).duelStake('ben'), 3);
      expect(_match(players: rich, round: 10).duelStake('cy'), 2);
    });

    test('Duel: Merits from the bank when the loser has no Credit', () {
      final m = _match(players: [_ana, _ben]).duel(
        'ana',
        'ben',
        aRights: 3,
        bRights: 0,
        aTime: Duration.zero,
        bTime: Duration.zero,
      );
      expect(m.player('ana').merits, 5 + RushRules.duelMeritsInstead);
      expect(m.player('ana').credits, 0);
    });

    test('Duel: a Shield keeps the Credits, the winner gets Merits', () {
      final m =
          _match(
            players: [
              _ana,
              _ben.copyWith(credits: 2, items: [RushItem.shield]),
            ],
          ).duel(
            'ana',
            'ben',
            aRights: 3,
            bRights: 0,
            aTime: Duration.zero,
            bTime: Duration.zero,
          );
      expect(m.player('ben').credits, 2);
      expect(m.player('ben').items, isEmpty);
      expect(m.player('ana').merits, 10);
    });

    test('Group Study: both right is a Credit each', () {
      final m = _match().groupStudy('ana', 'ben', aRight: true, bRight: true);
      expect(m.player('ana').credits, 1);
      expect(m.player('ben').credits, 1);
      expect(m.player('ana').groupCredits, 1);
    });

    test('Group Study: otherwise Merits for the one who was right', () {
      final m = _match().groupStudy('ana', 'ben', aRight: false, bRight: true);
      expect(m.player('ana').merits, 5);
      expect(m.player('ben').merits, 7);
      expect(m.player('ben').credits, 0);
    });

    test('Pop Quiz: Merits for right answers, more for the fastest', () {
      final m = _match().popQuiz({
        'ana': const Duration(seconds: 4),
        'cy': const Duration(seconds: 2),
      });
      expect(m.player('ana').merits, 7);
      expect(m.player('ben').merits, 5);
      expect(m.player('cy').merits, 9);
    });
  });

  group("Ollie's Event", () {
    RushMatch draw(RushMatch m) => m.drawEvent(Random(1)).$1;

    test('Library hours pays Merits', () {
      final m = draw(_match(events: const [RushEventCard.libraryHours]));
      expect(m.active.merits, 8);
      expect(m.events, isEmpty);
    });

    test('Lost notes costs Merits, never below 0, unless a Shield', () {
      expect(
        draw(_match(events: const [RushEventCard.lostNotes])).active.merits,
        2,
      );
      expect(
        draw(
          _match(
            players: [_ana.copyWith(merits: 1), _ben],
            events: const [RushEventCard.lostNotes],
          ),
        ).active.merits,
        0,
      );
      final shielded = draw(
        _match(
          players: [
            _ana.copyWith(items: [RushItem.shield]),
            _ben,
          ],
          events: const [RushEventCard.lostNotes],
        ),
      );
      expect(shielded.active.merits, 5);
      expect(shielded.active.items, isEmpty);
    });

    test('Fire drill moves everyone back 2', () {
      final m = draw(
        _match(
          players: [_at(_ana, 5), _at(_ben, 1)],
          events: const [RushEventCard.fireDrill],
        ),
      );
      expect(m.player('ana').position, 3);
      expect(m.player('ben').position, 23);
    });

    test('Scholarship: a Credit for last place', () {
      final m = draw(
        _match(
          players: [_ana.copyWith(credits: 2), _ben, _cy.copyWith(merits: 9)],
          events: const [RushEventCard.scholarship],
        ),
      );
      expect(m.player('ben').credits, 1);
      expect(m.player('cy').credits, 0);
    });

    test('an empty deck is shuffled again', () {
      final (m, card) = _match().drawEvent(Random(1));
      expect(RushEventCard.values, contains(card));
      expect(m.events, hasLength(RushEventCard.values.length - 1));
    });

    test('Extra credit pays only a right answer', () {
      expect(_match().extraCredit('ana', right: true).active.credits, 1);
      expect(_match().extraCredit('ana', right: false).active.credits, 0);
    });
  });

  group('turns and rounds', () {
    test('the turn passes on, then the round', () {
      var m = _match();
      m = m.nextTurn(Random(1));
      expect((m.round, m.active.id), (1, 'ben'));
      m = m.nextTurn(Random(1)).nextTurn(Random(1));
      expect((m.round, m.active.id), (2, 'ana'));
    });

    test('last place alone gets a free item from round 2', () {
      final m = _match(
        players: [_ana.copyWith(credits: 1), _ben.copyWith(credits: 1), _cy],
        turn: 2,
      ).nextTurn(Random(1));
      expect(m.round, 2);
      expect(m.player('cy').items, hasLength(1));
      expect(m.log.last.kind, RushNoteKind.help);
    });

    test('no help when everyone is level, or the slots are full', () {
      expect(
        _match(
          turn: 2,
        ).nextTurn(Random(1)).players.every((p) => p.items.isEmpty),
        isTrue,
      );
      final full = [RushItem.notes, RushItem.notes, RushItem.notes];
      final m = _match(
        players: [
          _ana.copyWith(credits: 1),
          _cy.copyWith(items: full),
        ],
        turn: 1,
      ).nextTurn(Random(1));
      expect(m.player('cy').items, full);
    });

    test('places at half time are kept for Comeback Kid', () {
      final m = _match(
        players: [_ana.copyWith(credits: 1), _ben],
        length: RushLength.quick,
        round: 4,
        turn: 1,
      ).nextTurn(Random(1));
      expect(m.player('ana').halfwayRank, 1);
      expect(m.player('ben').halfwayRank, 2);
    });

    test('Finals week is announced when it starts', () {
      final m = _match(
        players: [_ana, _ben],
        round: 9,
        turn: 1,
      ).nextTurn(Random(1));
      expect(m.isFinals, isTrue);
      expect(_kinds(m), contains(RushNoteKind.finalsWeek));
    });

    test('the match ends after the last round', () {
      final m = _match(
        players: [_ana, _ben],
        length: RushLength.quick,
        round: 8,
        turn: 1,
      ).nextTurn(Random(1));
      expect(m.finished, isTrue);
      expect(m.round, 8);
      expect(m.nextTurn(Random(1)), same(m));
    });
  });

  group('standings', () {
    test('Credits first, then Merits, then right answers', () {
      final m = _match(
        players: [
          _ana.copyWith(credits: 1, merits: 2),
          _ben.copyWith(credits: 1, merits: 9),
          _cy.copyWith(credits: 3),
        ],
      );
      expect([for (final p in m.standings) p.id], ['cy', 'ben', 'ana']);
      expect(m.rankOf('ana'), 3);
    });

    test('equal players share a place', () {
      final m = _match(players: [_ana, _ben, _cy.copyWith(credits: 1)]);
      expect([m.rankOf('cy'), m.rankOf('ana'), m.rankOf('ben')], [1, 2, 2]);
      expect(m.lastPlace.map((p) => p.id), ['ana', 'ben']);
    });

    test('the Bounty: alone at the top of the Credits, from round 3', () {
      final players = [_ana.copyWith(credits: 2), _ben, _cy];
      expect(_match(players: players, round: 2).bountyHolder, isNull);
      expect(_match(players: players, round: 3).bountyHolder, 'ana');
      expect(_match(round: 3).bountyHolder, isNull);
      expect(
        _match(
          players: [_ana.copyWith(credits: 2), _ben.copyWith(credits: 2)],
          round: 3,
        ).bountyHolder,
        isNull,
      );
    });
  });

  group('the end', () {
    test('awards go to the best at each, ties to the better place', () {
      final m = _match(
        players: [
          _ana.copyWith(rights: 9, duelsWon: 1, halfwayRank: 1),
          _ben.copyWith(credits: 2, rights: 9, groupCredits: 1, halfwayRank: 3),
          _cy.copyWith(credits: 1, halfwayRank: 2),
        ],
      );
      expect(m.awards, {
        RushAward.topOfTheClass: 'ben',
        RushAward.duelChampion: 'ana',
        RushAward.studyBuddy: 'ben',
        RushAward.comebackKid: 'ben',
      });
    });

    test('no award for nobody doing it', () {
      expect(_match().awards, isEmpty);
    });

    test('XP: right answers, finishing and a top-three place', () {
      final m = _match(
        players: [
          _ana.copyWith(credits: 3, rights: 12),
          _ben.copyWith(credits: 2, rights: 4),
          _cy.copyWith(credits: 1),
          const RushPlayer(id: 'dee', name: 'Dee', rights: 1),
        ],
      );
      expect(m.xpOf('ana'), 120 + 30 + 50);
      expect(m.xpOf('ben'), 40 + 30 + 30);
      expect(m.xpOf('cy'), 30 + 15);
      expect(m.xpOf('dee'), 10 + 30);
      expect(m.studyPointsOf('ana'), 20);
      expect(m.studyPointsOf('cy'), 4);
    });

    test('answers count right and wrong', () {
      final m = _match().answer('ana', right: true).answer('ana', right: false);
      expect((m.active.rights, m.active.answered), (1, 2));
    });
  });
}
