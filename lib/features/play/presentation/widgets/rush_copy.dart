import '../../../../core/format/count_noun.dart';
import '../../application/semester_rush_board.dart';
import '../../application/semester_rush_controller.dart';
import '../../application/semester_rush_match.dart';
import '../../application/semester_rush_rules.dart';

/// The words of Semester Rush (D-34): ClassMeet's own game, so every line
/// here is the app's, with no Figma copy behind it.
abstract final class RushCopy {
  static const title = 'Semester Rush';

  static String merits(int n) => countNoun(n, 'Merit');
  static String credits(int n) => countNoun(n, 'Credit');

  /// "Round 3 of 8".
  static String roundOf(RushMatch m) =>
      'Round ${m.round} of ${m.length.rounds}';
  static const finalsWeek = 'Finals week';

  /// "You" or the classmate's name.
  static String who(RushMatch m, String id) =>
      id == RushState.you ? 'You' : m.player(id).name;

  /// "Your" or "Mika's".
  static String whose(RushMatch m, String id) =>
      id == RushState.you ? 'Your' : "${m.player(id).name}'s";

  static String turnOf(RushMatch m, String id) => '${whose(m, id)} turn';

  static String spaceAt(int index) => RushBoard.spaceAt(index).label;

  // ── Choosing ───────────────────────────────────────────────────────────

  static const chooseTitle = 'Your turn';
  static const chooseBody =
      'Pick a difficulty. A harder question rolls a bigger die and pays '
      'more Merits.';
  static const itemsHeading = 'Use an item first';

  /// "True or false · roll 1–4 · +1 Merit".
  static String difficultyLine(RushDifficulty d) =>
      '${d.mode.label} · roll 1–${d.dieSides} · +${merits(d.merits)}';

  static String useItemLabel(RushItem item) => switch (item) {
    RushItem.extraDie => 'Roll an Extra die',
    RushItem.trap => 'Set a Trap here',
    RushItem.swap => 'Swap places',
    RushItem.notes => 'Use Notes',
    RushItem.shield => 'Shield',
  };

  static String swapWith(String name) => 'Swap with $name';

  // ── Questions ──────────────────────────────────────────────────────────

  /// What the question on screen is for.
  static String askHeading(RushState s) {
    final ask = s.ask!;
    final m = s.match;
    final other = ask.otherId == null ? '' : who(m, ask.otherId!);
    return switch (ask.kind) {
      RushAskKind.turn => 'Your turn · ${ask.difficulty.label}',
      RushAskKind.along => "$other's turn · Answer along",
      RushAskKind.examHall =>
        'Exam Hall · Question ${ask.index} of ${ask.count}',
      RushAskKind.duel => 'Duel with $other · ${ask.index} of ${ask.count}',
      RushAskKind.popQuiz => 'Pop Quiz · Everyone answers',
      RushAskKind.groupStudy => 'Group Study with $other',
      RushAskKind.shortcut => 'Shortcut',
      RushAskKind.extraCredit => 'Extra credit',
    };
  }

  /// What a right answer does.
  static String askStakes(RushState s) {
    final ask = s.ask!;
    final m = s.match;
    return switch (ask.kind) {
      RushAskKind.turn =>
        'You rolled ${s.rollTotal}. Right: move ${s.rollTotal}. '
            'Wrong: move 1.',
      RushAskKind.along =>
        '${who(m, ask.otherId!)} rolled ${s.rollTotal}. Everyone answers '
            'the same question: right earns you '
            '${merits(RushRules.studyAlongMerits)}.',
      RushAskKind.examHall =>
        'Each right answer earns '
            '${credits(RushRules.examCredits * (m.isFinals ? 2 : 1))}.',
      RushAskKind.duel => 'Win more of the 3 questions to take a Credit.',
      RushAskKind.popQuiz =>
        'Right earns ${merits(RushRules.popQuizMerits)}; the fastest right '
            'answer earns ${RushRules.popQuizFastestBonus} more.',
      RushAskKind.groupStudy => 'Both right: a Credit each.',
      RushAskKind.shortcut => 'Right: jump to the next Exam Hall.',
      RushAskKind.extraCredit => 'Right: +${credits(1)}.',
    };
  }

  static const notesLabel = 'Use Notes';
  static const submitLabel = 'Submit';
  static const continueLabel = 'Continue';

  /// "12 s" left on the timer.
  static String secondsLeft(int s) => '$s s';

  static const right = 'Right!';
  static const wrong = 'Not quite';
  static const timeUp = "Time's up";
  static String answerIs(String answer) => 'Answer: $answer';
  static const othersHeading = 'Everyone else';
  static const gotIt = 'Right';
  static const missedIt = 'Missed';

  /// Online: someone has not answered yet (D-36).
  static const stillAnswering = 'Answering…';

  // ── Picking, events, Canteen ───────────────────────────────────────────

  static String pickTitle(RushPick pick) => switch (pick) {
    RushPick.duel => 'Duel: pick a rival',
    RushPick.groupStudy => 'Group Study: pick a partner',
  };

  static String pickBody(RushPick pick) => switch (pick) {
    RushPick.duel =>
      'You both answer the same 3 questions. More right answers takes a '
          'Credit.',
    RushPick.groupStudy =>
      'You both answer the same question. Both right: a Credit each.',
  };

  /// "2 Credits · 7 Merits".
  static String scoreOf(RushPlayer p) =>
      '${credits(p.credits)} · ${merits(p.merits)}';

  static String eventTitle(RushEventCard card) =>
      "Ollie's Event: ${card.label}";

  static const canteenTitle = 'Canteen';
  static String canteenBody(RushPlayer me) =>
      'You have ${merits(me.merits)} and '
      '${countNoun(RushRules.itemSlots - me.items.length, 'free slot')}.';
  static String priceOf(int merits) => RushCopy.merits(merits);
  static const creditTitle = 'A Credit';
  static const creditLine = 'One per visit. Credits win the match.';
  static const buyLabel = 'Buy';
  static const leaveLabel = 'Leave the Canteen';

  // ── Watching the board ─────────────────────────────────────────────────

  /// "Mika moves 4 spaces", "You take the Shortcut".
  static String moveTitle(RushMatch m, RushWalk walk) {
    final name = who(m, walk.playerId);
    final you = walk.playerId == RushState.you;
    if (walk.jumps) return '$name ${you ? 'take' : 'takes'} the Shortcut';
    return '$name ${you ? 'move' : 'moves'} '
        '${countNoun(walk.steps, 'space')}';
  }

  /// Why the token walks, and where it stops.
  static String moveBody(RushWalk walk) {
    final why = switch (walk.kind) {
      RushWalkKind.right => 'Right answer: the die counts.',
      RushWalkKind.missed => 'Missed: just 1 space.',
      RushWalkKind.freePeriod => 'Free period: a free roll.',
      RushWalkKind.shortcut => 'Right answer: on to the next Exam Hall.',
    };
    return '$why Stops on ${spaceAt(walk.to)}.';
  }

  /// What the player whose turn begins chose and rolled.
  static String startBody(RushState s) {
    final d = s.difficulty;
    final rolled = 'rolled ${s.rollTotal}';
    final line = d == null ? 'They $rolled.' : 'Picked ${d.label}, $rolled.';
    return '$line Right moves ${s.rollTotal}, wrong moves 1.';
  }

  // ── The turn's summary ─────────────────────────────────────────────────

  static const nextTurnLabel = 'Next turn';
  static const nothingHappened = 'A quiet turn.';

  /// One line of what the match did.
  static String noteText(RushMatch m, RushNote n) {
    final name = who(m, n.playerId);
    final other = n.otherId == null ? '' : who(m, n.otherId!);
    final otherOwn = n.otherId == null ? '' : whose(m, n.otherId!);
    return switch (n.kind) {
      RushNoteKind.moved => switch (n.right) {
        true =>
          '$name answered right and moved ${n.amount} to '
              '${spaceAt(n.at!)}.',
        false => '$name missed and moved 1 to ${spaceAt(n.at!)}.',
        null => '$name moved ${n.amount} to ${spaceAt(n.at!)}.',
      },
      RushNoteKind.allowance =>
        '$name passed Enrollment: +${merits(n.amount)}.',
      RushNoteKind.trapSet => '$name set a Trap on ${spaceAt(n.amount)}.',
      RushNoteKind.trapSprung =>
        '$name stopped on $otherOwn Trap: −${merits(n.amount)}.',
      RushNoteKind.shieldUsed =>
        '${whose(m, n.playerId)} Shield blocked a loss.',
      RushNoteKind.bought =>
        '$name bought ${n.item!.label} for ${merits(n.amount)}.',
      RushNoteKind.boughtCredit =>
        '$name bought a Credit for ${merits(RushRules.creditPrice)}.',
      RushNoteKind.itemUsed => '$name used ${n.item!.label}.',
      RushNoteKind.swapped => '$name swapped places with $other.',
      RushNoteKind.help => '$name got a free ${n.item!.label} for last place.',
      RushNoteKind.duelWon =>
        n.amount > 0
            ? '$name won the Duel with $other: +${credits(n.amount)}.'
            : '$name won the Duel with $other: '
                  '+${merits(RushRules.duelMeritsInstead)}.',
      RushNoteKind.duelDraw => '$name and $other drew the Duel.',
      RushNoteKind.examHall =>
        n.amount > 0
            ? '$name earned ${credits(n.amount)} at the Exam Hall.'
            : '$name earned no Credit at the Exam Hall.',
      RushNoteKind.groupStudy =>
        n.amount > 0
            ? '$name and $other were both right: +${credits(n.amount)} each.'
            : '$name and $other were not both right.',
      RushNoteKind.popQuiz =>
        '$name answered the Pop Quiz fastest: +${merits(n.amount)}.',
      RushNoteKind.event =>
        '$name drew ${n.card!.label}: ${n.card!.description}',
      RushNoteKind.scholarship =>
        '$name got a Scholarship: +${credits(n.amount)}.',
      RushNoteKind.lostMerits => '$name lost ${merits(n.amount)}.',
      RushNoteKind.finalsWeek => 'Finals week! Exam Halls and Duels pay more.',
    };
  }

  // ── The end ────────────────────────────────────────────────────────────

  static String winnerLine(RushMatch m) {
    final top = m.standings.first;
    final shared = m.players.where((p) => m.rankOf(p.id) == 1).length > 1;
    if (shared) return 'A shared first place!';
    return top.id == RushState.you
        ? 'You won the semester!'
        : '${top.name} won the semester.';
  }

  static String placeOf(int rank) => switch (rank) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${rank}th',
  };

  static const standingsHeading = 'Standings';
  static const awardsHeading = 'Awards';
  static const reviewHeading = 'Review your misses';
  static const noMisses = 'No misses. Well studied!';
  static String rewardOf(RushState s) =>
      '${s.xp} XP converted to ${countNoun(s.studyPoints, 'study point')}';
  static const rewardDetail =
      '10 XP per right answer, 30 for finishing, and 50, 30 or 15 for a '
      'top-three place.';
  static const rewardFailed =
      "Couldn't save this match. Your XP and study points weren't added.";
  static const playAgainLabel = 'Play again';
  static const doneLabel = 'Done';

  // ── Online (D-36) ──────────────────────────────────────────────────────

  /// A button that also goes on by itself: "Next turn · 5 s".
  static String goesOnIn(String label, int s) => '$label · ${secondsLeft(s)}';

  /// The answer's Continue while others still answer: "Waiting for Mika"
  /// or "Waiting for 2 players".
  static String waitingFor(RushMatch m, List<String> ids) => ids.length == 1
      ? 'Waiting for ${who(m, ids.single)}'
      : 'Waiting for ${countNoun(ids.length, 'player')}';

  /// What happens on the user's step when its clock runs out.
  static String whenTimeRunsOut(RushPhase phase) => switch (phase) {
    RushPhase.choosing => 'When time runs out: Medium, no item.',
    RushPhase.picking => 'When time runs out, a player is picked for you.',
    RushPhase.shopping => 'The Canteen closes when time runs out.',
    _ => '',
  };

  /// The waiting panel's title: whom the match waits for, and for what.
  static String waitTitle(RushMatch m, RushWait? wait) {
    if (wait == null || wait.ids.isEmpty) return waitingMoment;
    final ids = wait.ids;
    final name = ids.length == 1 ? who(m, ids.single) : null;
    return switch (wait.kind) {
      RushWaitKind.choosing => '$name is choosing',
      RushWaitKind.picking => '$name is picking a player',
      RushWaitKind.shopping => '$name is at the Canteen',
      RushWaitKind.answering => waitingFor(m, ids),
    };
  }

  static String waitBody(RushWaitKind? kind) => switch (kind) {
    RushWaitKind.choosing => 'A difficulty, and maybe an item first.',
    RushWaitKind.picking => 'A rival for a Duel or a partner to study with.',
    RushWaitKind.shopping => 'Buying items or a Credit with their Merits.',
    RushWaitKind.answering => "They're answering the question.",
    null => 'The match goes on in a moment.',
  };
  static const waitingMoment = 'One moment';

  /// A computer plays for them past the clock.
  static const waitLimitNote =
      'Out of time counts as no answer, and a computer plays for anyone '
      'who misses two turns.';

  /// Tags on the standings: the seat's player is not playing for themselves.
  static const awayTag = 'Away';
  static const leftTag = 'Left';
  static const computerTag = 'Computer';

  /// The tag of [id] on the standings online: Left, Away, or Computer for a
  /// computer classmate; none for someone playing, or offline.
  static String? tagOf(RushState s, String id) {
    if (!s.online) return null;
    if (s.left.contains(id)) return leftTag;
    if (s.away.contains(id)) return awayTag;
    if (id != RushState.you && !s.people.contains(id)) return computerTag;
    return null;
  }

  static const awayTitle = "You're away";
  static const awayBody =
      'You missed two turns, so a computer plays for you. Come back to play '
      'your next turn yourself.';
  static const imBackLabel = "I'm back";

  static const leaveTitle = 'Leave the match?';
  static const leaveBody =
      "A computer plays your seat for the rest of the match. You won't get "
      'XP or study points for it.';
  static const leaveSoloBody =
      "The match ends here, and you won't get XP or study points for it.";

  static const unplayableTitle = 'Not enough questions';
  static const unplayableBody =
      'Semester Rush needs a quiz with at least 12 questions.';
}
