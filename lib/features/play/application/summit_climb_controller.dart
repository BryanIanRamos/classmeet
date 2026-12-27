import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/mascot.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'missed_answer.dart';

/// The rules of a Summit Climb (D-49): you and two computer classmates on
/// one rope, climbing a mountain by answering a quiz.
///
/// The route has [legs] legs of [stepsPerLeg] switchbacks; each right
/// answer climbs one. A wrong answer (or the clock running out) is a slip:
/// the next question is a quick pull, and missing it too costs the rope
/// one. A classmate who slips is pulled up the same way. The rope holds
/// [rope]; at 0 it snaps. A storm climbs [stormPerQuestion] steps with
/// every question; if it reaches the last climber the climb is over. Each
/// camp mends the rope, pushes the storm back, and the team votes for one
/// piece of gear. Once a leg the team can be asked; once a leg a "rope
/// clue" question shares out clues that rule answers out.
///
/// Games never award talons (paid only): a climb earns study points.
abstract final class SummitClimbRules {
  static const legs = 4;
  static const stepsPerLeg = 3;
  static const steps = legs * stepsPerLeg;

  /// The rope's strength, full.
  static const rope = 6;

  static const secondsPerQuestion = 20;
  static const pullSeconds = 10;

  /// How far below the team the storm starts and how fast it climbs, in
  /// steps.
  static const stormStart = -3.0;
  static const stormPerQuestion = 0.35;

  /// The storm is never further than this below the last climber (in
  /// steps), so a quick team cannot leave it behind for good.
  static const stormMaxLag = 3.0;

  /// The rope's spacing: the last climber is this many steps behind the
  /// leader.
  static const ropeSpan = 0.6;

  /// What each camp does by itself: the rope is mended by one and the
  /// storm pushed back by [campStormBack] questions.
  static const campRope = 1;
  static const campStormBack = 2;

  /// Gear: the rope mended by two, the storm held back three questions,
  /// two wrong answers taken away on the next question (one wrong answer
  /// always stays; a true-or-false question waits for the next).
  static const gearRope = 2;
  static const gearTentQuestions = 3;
  static const lanternHides = 2;

  /// The rope clue is a leg's second switchback.
  static const clueStep = 1;

  /// Jun shares their clue this many seconds into the question.
  static const lateClueSeconds = 6;

  /// How often a classmate who answered wrong slips (when you got it right
  /// and nobody has slipped yet this leg).
  static const mateSlipChance = 0.4;

  /// Study points: per switchback, per classmate you pulled up, and for
  /// making the summit.
  static const pointsPerStep = 5;
  static const pointsPerRescue = 10;
  static const summitBonus = 40;

  /// XP per study point (as Streak Run: 10).
  static const xpPerStudyPoint = 10;
}

/// A classmate on the rope (computer-played).
enum SummitMate {
  mika(
    'Mika',
    0.78,
    OwlLook(
      feathers: OwlFeathers.forest,
      accent: OwlAccent.sky,
      hat: OwlHat.beanie,
      glasses: OwlGlasses.none,
      neckwear: OwlNeckwear.scarf,
    ),
  ),
  jun(
    'Jun',
    0.62,
    OwlLook(
      feathers: OwlFeathers.rose,
      accent: OwlAccent.ember,
      hat: OwlHat.none,
      neckwear: OwlNeckwear.bowTie,
    ),
  );

  const SummitMate(this.label, this.accuracy, this.look);

  final String label;

  /// How often they answer right.
  final double accuracy;
  final OwlLook look;

  /// On the rope, by their own id (`mika`).
  SummitTeammate get teammate =>
      SummitTeammate(id: name, name: label, accuracy: accuracy, look: look);
}

/// Someone on the rope beside you (D-49, D-52): a computer classmate, or a
/// person of the room, who answers for themselves.
final class SummitTeammate {
  const SummitTeammate({
    required this.id,
    required this.name,
    required this.accuracy,
    this.look,
    this.isPerson = false,
  });

  /// A computer classmate's own id (`mika`), or the seat's id.
  final String id;
  final String name;

  /// How often they answer right when the computer plays them: a computer
  /// classmate always, a person only while away or after leaving.
  final double accuracy;

  /// A computer classmate's owl; null for a person, whose own owl shows.
  final OwlLook? look;
  final bool isPerson;
}

/// A piece of team gear, voted for at a camp.
enum SummitGear {
  rope('Rope', 'Mends the team rope by 2.'),
  lantern('Lantern', 'Takes 2 wrong answers away on the next question.'),
  tent('Tent', 'Holds the storm back 3 questions.');

  const SummitGear(this.label, this.line);

  final String label;
  final String line;
}

/// What kind of question is up.
enum SummitAsk {
  /// A switchback: right climbs one.
  climb,

  /// A rope clue: everyone holds a clue that rules an answer out.
  clue,

  /// A quick pull for whoever slipped.
  pull,
}

/// Where a climb stands.
enum SummitPhase { question, camp, summit, snapped, stormed }

/// Who slipped and hangs on the rope: you, or a teammate.
final class SummitSlip {
  const SummitSlip.you() : mate = null;
  const SummitSlip.mate(SummitTeammate this.mate);

  final SummitTeammate? mate;
  bool get isYou => mate == null;

  /// [SummitClimbState.you], or the teammate's id.
  String get id => mate?.id ?? SummitClimbState.you;
  String get label => mate?.name ?? 'You';
}

/// What just happened, for the line under the mountain.
enum SummitNews {
  none,
  climbed,
  youSlipped,
  mateSlipped,
  pulledUp,
  ropeFrayed,
  campReached,
}

/// Rolls the computer classmates' dice. Tests and renders swap it for one
/// they control.
abstract interface class SummitDice {
  /// True with probability [p].
  bool chance(double p);

  /// A whole number below [n].
  int below(int n);
}

final class _RandomDice implements SummitDice {
  _RandomDice([int? seed]) : _random = math.Random(seed);
  final math.Random _random;

  @override
  bool chance(double p) => _random.nextDouble() < p;

  @override
  int below(int n) => _random.nextInt(n);
}

final summitDiceProvider = Provider<SummitDice>((_) => _RandomDice());

/// Whether the climb's clock ticks. Tests and renders turn it off and call
/// [SummitClimbController.tick] themselves.
final summitClimbClockProvider = Provider<bool>((_) => true);

/// A climb in progress, then its result.
final class SummitClimbState {
  const SummitClimbState({
    required this.deck,
    this.team = const [],
    this.online = false,
    this.hostId = you,
    this.drawn = 0,
    this.step = 0,
    this.rope = SummitClimbRules.rope,
    this.storm = SummitClimbRules.stormStart,
    this.phase = SummitPhase.question,
    this.ask = SummitAsk.climb,
    this.slip,
    this.secondsLeft = SummitClimbRules.secondsPerQuestion,
    this.elapsed = 0,
    this.picked = noPick,
    this.timedOut = false,
    this.mateRight = const {},
    this.mateAnsweredAt = const {},
    this.mateOption = const {},
    this.pending = const {},
    this.away = const {},
    this.left = const {},
    this.hidden = const {},
    this.clues = const [],
    this.suggestion,
    this.asking,
    this.askedLeg = -1,
    this.mateSlipLeg = -1,
    this.lantern = false,
    this.votes = const {},
    this.gear,
    this.news = SummitNews.none,
    this.newsWho,
    this.newsAbout,
    this.asked = 0,
    this.right = 0,
    this.mateRightCount = const {},
    this.rescues = 0,
    this.mateRescues = const {},
    this.missed = const [],
    this.saved = false,
    this.saveFailed = false,
  });

  static const noPick = -1;

  /// Your id in the per-climber maps ([votes], [clues], [newsWho] …).
  static const you = 'you';

  /// The quiz's questions, shuffled; drawn in turn, again from the top if
  /// the climb needs more.
  final List<Question> deck;

  /// The two on the rope beside you: on the left, then on the right.
  final List<SummitTeammate> team;

  /// Played with friends in a room (D-52).
  final bool online;

  /// Whose vote settles a tie at camp: you, or the room's host.
  final String hostId;
  final int drawn;

  /// Switchbacks climbed, 0 to [SummitClimbRules.steps].
  final int step;
  final int rope;

  /// The storm's height in steps (below 0 is under Base).
  final double storm;
  final SummitPhase phase;
  final SummitAsk ask;

  /// Who hangs on the rope; null when everyone is on the path.
  final SummitSlip? slip;

  final int secondsLeft;

  /// Seconds the question has been up.
  final int elapsed;
  final int picked;
  final bool timedOut;

  /// How each teammate answered the question (by id), and when (in
  /// seconds) they lock it in.
  final Map<String, bool> mateRight;
  final Map<String, int> mateAnsweredAt;

  /// The option each person of the room picked.
  final Map<String, int> mateOption;

  /// People of the room whose answer (or camp vote) has not come yet.
  final Set<String> pending;

  /// People of the room a computer climbs for: away, or gone for good.
  final Set<String> away;
  final Set<String> left;

  /// Options the Lantern took away.
  final Set<int> hidden;

  /// The rope clue's pieces: whose (an id), and the option it rules out.
  final List<(String, int)> clues;

  /// The team's suggestion once asked: who (an id), and the option.
  final (String, int)? suggestion;

  /// The person asked for a suggestion, until their answer comes.
  final String? asking;

  /// The leg the team was last asked on, and the leg a classmate last
  /// slipped on.
  final int askedLeg;
  final int mateSlipLeg;

  /// The Lantern lights the next question.
  final bool lantern;

  /// At a camp: each climber's vote (by id), and the gear the team took.
  final Map<String, SummitGear> votes;
  final SummitGear? gear;

  final SummitNews news;

  /// Who the news is by (who slipped, who pulled) and, for a pull, who
  /// was pulled: ids.
  final String? newsWho;
  final String? newsAbout;

  /// Questions asked, and the ones you got right.
  final int asked;
  final int right;
  final Map<String, int> mateRightCount;

  /// Teammates you pulled up, and those each teammate pulled up.
  final int rescues;
  final Map<String, int> mateRescues;
  final List<MissedQuestion> missed;
  final bool saved;
  final bool saveFailed;

  Question get question => deck[(drawn - 1) % deck.length];

  int get leg => math.min(step ~/ SummitClimbRules.stepsPerLeg, 3);

  /// The team's place on the mountain in legs, for the mountain.
  double get height => step / SummitClimbRules.stepsPerLeg;

  /// The storm in legs.
  double get stormHeight => storm / SummitClimbRules.stepsPerLeg;

  /// The teammate with [id], if on the rope.
  SummitTeammate? mateOf(String id) {
    for (final mate in team) {
      if (mate.id == id) return mate;
    }
    return null;
  }

  /// "You", or the teammate's name.
  String nameOf(String id) => id == you ? 'You' : (mateOf(id)?.name ?? id);

  /// Whether [mate] answers the question themselves: a person of the room
  /// who is there.
  bool answersThemselves(SummitTeammate mate) =>
      mate.isPerson && !away.contains(mate.id) && !left.contains(mate.id);

  /// You have answered (or run out of time).
  bool get answered => picked != noPick || timedOut;

  /// Someone of the room is still answering (or voting).
  bool get waiting => pending.isNotEmpty;

  /// The question is over: you and everyone of the room answered, or the
  /// clock ran out.
  bool get done => answered && !waiting;
  bool get youRight =>
      picked != noPick && picked == question.correctIndex && !timedOut;

  bool get finished =>
      phase == SummitPhase.summit ||
      phase == SummitPhase.snapped ||
      phase == SummitPhase.stormed;
  bool get won => phase == SummitPhase.summit;

  /// How many questions until the storm reaches the last climber.
  int get stormQuestions => math.max(
    0,
    ((step - SummitClimbRules.ropeSpan - storm) /
            SummitClimbRules.stormPerQuestion)
        .ceil(),
  );

  bool get canAsk =>
      phase == SummitPhase.question &&
      ask == SummitAsk.climb &&
      !answered &&
      askedLeg != leg;

  int get studyPoints =>
      step * SummitClimbRules.pointsPerStep +
      rescues * SummitClimbRules.pointsPerRescue +
      (won ? SummitClimbRules.summitBonus : 0);

  int get xp => studyPoints * SummitClimbRules.xpPerStudyPoint;

  /// Whether the teammate [id] has locked in their answer.
  bool mateAnswered(String id) =>
      !pending.contains(id) &&
      (answered || elapsed >= (mateAnsweredAt[id] ?? 0));

  /// The rope clue's pieces shared so far: yours and the first teammate's
  /// at once, the second's a moment later.
  List<(String, int)> get sharedClues => [
    for (final (i, clue) in clues.indexed)
      if (i < 2 || answered || elapsed >= SummitClimbRules.lateClueSeconds)
        clue,
  ];

  SummitClimbState copyWith({
    int? drawn,
    int? step,
    int? rope,
    double? storm,
    SummitPhase? phase,
    SummitAsk? ask,
    SummitSlip? Function()? slip,
    int? secondsLeft,
    int? elapsed,
    int? picked,
    bool? timedOut,
    Map<String, bool>? mateRight,
    Map<String, int>? mateAnsweredAt,
    Map<String, int>? mateOption,
    Set<String>? pending,
    Set<String>? away,
    Set<String>? left,
    Set<int>? hidden,
    List<(String, int)>? clues,
    (String, int)? Function()? suggestion,
    String? Function()? asking,
    int? askedLeg,
    int? mateSlipLeg,
    bool? lantern,
    Map<String, SummitGear>? votes,
    SummitGear? Function()? gear,
    SummitNews? news,
    String? Function()? newsWho,
    String? Function()? newsAbout,
    int? asked,
    int? right,
    Map<String, int>? mateRightCount,
    int? rescues,
    Map<String, int>? mateRescues,
    List<MissedQuestion>? missed,
    bool? saved,
    bool? saveFailed,
  }) => SummitClimbState(
    deck: deck,
    team: team,
    online: online,
    hostId: hostId,
    drawn: drawn ?? this.drawn,
    step: step ?? this.step,
    rope: rope ?? this.rope,
    storm: storm ?? this.storm,
    phase: phase ?? this.phase,
    ask: ask ?? this.ask,
    slip: slip != null ? slip() : this.slip,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    elapsed: elapsed ?? this.elapsed,
    picked: picked ?? this.picked,
    timedOut: timedOut ?? this.timedOut,
    mateRight: mateRight ?? this.mateRight,
    mateAnsweredAt: mateAnsweredAt ?? this.mateAnsweredAt,
    mateOption: mateOption ?? this.mateOption,
    pending: pending ?? this.pending,
    away: away ?? this.away,
    left: left ?? this.left,
    hidden: hidden ?? this.hidden,
    clues: clues ?? this.clues,
    suggestion: suggestion != null ? suggestion() : this.suggestion,
    asking: asking != null ? asking() : this.asking,
    askedLeg: askedLeg ?? this.askedLeg,
    mateSlipLeg: mateSlipLeg ?? this.mateSlipLeg,
    lantern: lantern ?? this.lantern,
    votes: votes ?? this.votes,
    gear: gear != null ? gear() : this.gear,
    news: news ?? this.news,
    newsWho: newsWho != null ? newsWho() : this.newsWho,
    newsAbout: newsAbout != null ? newsAbout() : this.newsAbout,
    asked: asked ?? this.asked,
    right: right ?? this.right,
    mateRightCount: mateRightCount ?? this.mateRightCount,
    rescues: rescues ?? this.rescues,
    mateRescues: mateRescues ?? this.mateRescues,
    missed: missed ?? this.missed,
    saved: saved ?? this.saved,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// Runs a Summit Climb on a quiz's questions (D-49). The screen drives the
/// clock with [tick] and moves on with [next] once the question is over;
/// at a camp [vote] picks the gear and [leaveCamp] climbs on. At the end
/// the missed questions go to the Mistake Bank and the study points are
/// added.
class SummitClimbController extends AsyncNotifier<SummitClimbState> {
  SummitClimbController(this.quizId);

  final String quizId;

  SummitDice get _dice => ref.read(summitDiceProvider);

  @override
  Future<SummitClimbState> build() async {
    final questions = await ref
        .watch(quizRepositoryProvider)
        .fetchQuestions(quizId);
    final start = SummitClimbState(
      deck: _deckOf(questions),
      team: [for (final mate in SummitMate.values) mate.teammate],
    );
    if (start.deck.isEmpty) return start;
    return _draw(start, SummitAsk.climb);
  }

  /// The playable questions, shuffled with the dice, so a test's dice give
  /// a known order.
  List<Question> _deckOf(List<Question> questions) {
    final deck = [
      for (final q in questions)
        if (q.options.length >= 2) q,
    ];
    for (var i = deck.length - 1; i > 0; i--) {
      final j = _dice.below(i + 1);
      final t = deck[i];
      deck[i] = deck[j];
      deck[j] = t;
    }
    return deck;
  }

  SummitClimbState? get _playing {
    final climb = state.value;
    if (climb == null || climb.finished || climb.deck.isEmpty) return null;
    return climb;
  }

  /// The next question from the deck, as [ask]. Computer classmates (and
  /// people a computer climbs for) answer at once; people of the room are
  /// awaited ([SummitClimbState.pending]), except one who hangs on the
  /// rope.
  SummitClimbState _draw(SummitClimbState s, SummitAsk ask) {
    final drawn = s.drawn + 1;
    final q = s.deck[(drawn - 1) % s.deck.length];
    final seconds = ask == SummitAsk.pull
        ? SummitClimbRules.pullSeconds
        : SummitClimbRules.secondsPerQuestion;
    final hanging = ask == SummitAsk.pull ? s.slip?.mate?.id : null;
    final asked = {
      for (final m in s.team)
        if (s.answersThemselves(m) && m.id != hanging) m.id,
    };
    final rolled = [
      for (final m in s.team)
        if (!asked.contains(m.id)) m,
    ];
    final right = {for (final m in rolled) m.id: _dice.chance(m.accuracy)};
    final at = {for (final m in rolled) m.id: 2 + _dice.below(seconds ~/ 2)};
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex) i,
    ];
    // The Lantern always leaves one wrong answer; on a two-answer
    // question it waits for the next.
    final hides = s.lantern
        ? math.min(SummitClimbRules.lanternHides, wrong.length - 1)
        : 0;
    final hidden = ([
      ...wrong,
    ]..shuffle(math.Random(drawn))).take(hides).toSet();
    final clueAsk = ask == SummitAsk.clue && wrong.length >= 2;
    final holders = [SummitClimbState.you, for (final m in s.team) m.id];
    final clues = clueAsk
        ? [
            for (final (i, who) in holders.indexed)
              if (i < wrong.length) (who, wrong[i]),
          ]
        : const <(String, int)>[];
    return s.copyWith(
      drawn: drawn,
      phase: SummitPhase.question,
      ask: clueAsk ? SummitAsk.clue : ask,
      secondsLeft: seconds,
      elapsed: 0,
      picked: SummitClimbState.noPick,
      timedOut: false,
      mateRight: right,
      mateAnsweredAt: at,
      mateOption: const {},
      pending: asked,
      hidden: hidden,
      clues: clues,
      suggestion: () => null,
      asking: () => null,
      lantern: s.lantern && hides == 0,
      storm:
          math.max(
            s.storm,
            s.step - SummitClimbRules.ropeSpan - SummitClimbRules.stormMaxLag,
          ) +
          SummitClimbRules.stormPerQuestion,
    );
  }

  /// Answers the current question with option [option].
  void answer(int option) {
    final s = _playing;
    if (s == null ||
        s.phase != SummitPhase.question ||
        s.answered ||
        option < 0 ||
        option >= s.question.options.length ||
        s.hidden.contains(option)) {
      return;
    }
    state = AsyncData(_scored(s.copyWith(picked: option)));
  }

  /// One second passes. At zero the question is over: you missed it if you
  /// had not answered, and so did anyone of the room still answering.
  void tick() {
    final s = _playing;
    if (s == null || s.phase != SummitPhase.question || s.done) return;
    final left = s.secondsLeft - 1;
    final next = s.copyWith(
      secondsLeft: math.max(0, left),
      elapsed: s.elapsed + 1,
    );
    if (left > 0) {
      state = AsyncData(next);
      return;
    }
    final closed = _closed(next);
    state = AsyncData(
      closed.answered ? closed : _scored(closed.copyWith(timedOut: true)),
    );
  }

  /// Whoever of the room has not answered missed the question.
  SummitClimbState _closed(SummitClimbState s) => s.waiting
      ? s.copyWith(
          mateRight: {...s.mateRight, for (final id in s.pending) id: false},
          mateAnsweredAt: {
            ...s.mateAnsweredAt,
            for (final id in s.pending) id: s.elapsed,
          },
          pending: const {},
        )
      : s;

  /// Tallies your answer: right, or missed.
  SummitClimbState _scored(SummitClimbState s) {
    final right = s.youRight;
    return s.copyWith(
      asked: s.asked + 1,
      right: right ? s.right + 1 : s.right,
      missed: right
          ? s.missed
          : [
              ...s.missed,
              MissedQuestion(
                s.question,
                given: s.picked == SummitClimbState.noPick
                    ? null
                    : s.question.options[s.picked],
              ),
            ],
    );
  }

  /// Tallies the team's answers once the question is over.
  SummitClimbState _tallied(SummitClimbState s) {
    final counts = {...s.mateRightCount};
    for (final m in s.team) {
      if (s.mateRight[m.id] ?? false) counts[m.id] = (counts[m.id] ?? 0) + 1;
    }
    return s.copyWith(mateRightCount: counts);
  }

  /// Who answers "Ask the team": the person of the room with the best
  /// record so far, else the surest computer classmate.
  SummitTeammate _adviserOf(SummitClimbState s) {
    SummitTeammate? best;
    for (final m in s.team) {
      if (!s.answersThemselves(m)) continue;
      if (best == null ||
          (s.mateRightCount[m.id] ?? 0) > (s.mateRightCount[best.id] ?? 0)) {
        best = m;
      }
    }
    if (best != null) return best;
    return s.team.reduce((a, b) => b.accuracy > a.accuracy ? b : a);
  }

  /// Asks the team (once a leg): a teammate suggests an answer. A computer
  /// classmate is right as often as they usually are.
  void askTeam() {
    final s = _playing;
    if (s == null || !s.canAsk || s.team.isEmpty) return;
    final mate = _adviserOf(s);
    final q = s.question;
    final open = [
      for (var i = 0; i < q.options.length; i++)
        if (!s.hidden.contains(i) && i != q.correctIndex) i,
    ];
    final right = open.isEmpty || _dice.chance(mate.accuracy);
    final pick = right ? q.correctIndex : open[_dice.below(open.length)];
    state = AsyncData(
      s.copyWith(suggestion: () => (mate.id, pick), askedLeg: s.leg),
    );
  }

  /// After the question: the climb moves on.
  Future<void> next() async {
    final s = _playing;
    if (s == null || s.phase != SummitPhase.question || !s.done) return;
    final tallied = _tallied(s);
    final after = switch (s.ask) {
      SummitAsk.pull => _afterPull(tallied),
      SummitAsk.climb || SummitAsk.clue => _afterClimb(tallied),
    };
    await _settle(after);
  }

  SummitClimbState _afterClimb(SummitClimbState s) {
    if (!s.youRight) {
      return _draw(
        s.copyWith(
          slip: () => const SummitSlip.you(),
          news: SummitNews.youSlipped,
          newsWho: () => null,
        ),
        SummitAsk.pull,
      );
    }
    final step = s.step + 1;
    final climbed = s.copyWith(
      step: step,
      news: SummitNews.climbed,
      newsWho: () => null,
    );
    if (step >= SummitClimbRules.steps) {
      return climbed.copyWith(phase: SummitPhase.summit);
    }
    if (step % SummitClimbRules.stepsPerLeg == 0) {
      return _camp(climbed);
    }
    // A teammate who got it wrong may slip (once a leg).
    final leg = step ~/ SummitClimbRules.stepsPerLeg;
    if (s.mateSlipLeg != leg) {
      for (final m in s.team.reversed) {
        if (!(s.mateRight[m.id] ?? true) &&
            _dice.chance(SummitClimbRules.mateSlipChance)) {
          return _draw(
            climbed.copyWith(
              slip: () => SummitSlip.mate(m),
              mateSlipLeg: leg,
              news: SummitNews.mateSlipped,
              newsWho: () => m.id,
            ),
            SummitAsk.pull,
          );
        }
      }
    }
    final clue =
        step % SummitClimbRules.stepsPerLeg == SummitClimbRules.clueStep;
    return _draw(climbed, clue ? SummitAsk.clue : SummitAsk.climb);
  }

  SummitClimbState _afterPull(SummitClimbState s) {
    final slip = s.slip;
    // You pull, and so do the teammates still on the path: one right
    // answer is enough. Your own slip is yours to answer; in a room the
    // others pull you too (D-52).
    final helpers = slip == null
        ? const <SummitTeammate>[]
        : slip.isYou
        ? (s.online ? s.team : const <SummitTeammate>[])
        : [
            for (final m in s.team)
              if (m.id != slip.id) m,
          ];
    final helper = helpers.where((m) => s.mateRight[m.id] ?? false).firstOrNull;
    final pulled = s.youRight || helper != null;
    final mateRescues = {...s.mateRescues};
    if (!s.youRight && helper != null) {
      mateRescues[helper.id] = (mateRescues[helper.id] ?? 0) + 1;
    }
    final rope = pulled ? s.rope : s.rope - 1;
    final up = s.copyWith(
      slip: () => null,
      rope: rope,
      rescues: s.youRight && slip?.mate != null ? s.rescues + 1 : s.rescues,
      mateRescues: mateRescues,
      news: pulled ? SummitNews.pulledUp : SummitNews.ropeFrayed,
      newsWho: () =>
          s.youRight || helper == null ? SummitClimbState.you : helper.id,
      newsAbout: () => slip?.id,
    );
    if (rope <= 0) return up.copyWith(phase: SummitPhase.snapped);
    final clue =
        s.step % SummitClimbRules.stepsPerLeg == SummitClimbRules.clueStep;
    return _draw(up, clue ? SummitAsk.clue : SummitAsk.climb);
  }

  /// A camp: the rope mended, the storm pushed back, and the computer
  /// classmates' votes in; people of the room vote for themselves.
  SummitClimbState _camp(SummitClimbState s) {
    final voters = {
      for (final m in s.team)
        if (s.answersThemselves(m)) m.id,
    };
    return s.copyWith(
      phase: SummitPhase.camp,
      rope: math.min(SummitClimbRules.rope, s.rope + SummitClimbRules.campRope),
      storm:
          s.storm -
          SummitClimbRules.campStormBack * SummitClimbRules.stormPerQuestion,
      votes: {
        for (final m in s.team)
          if (!voters.contains(m.id))
            m.id: SummitGear.values[_dice.below(SummitGear.values.length)],
      },
      pending: voters,
      gear: () => null,
      news: SummitNews.campReached,
    );
  }

  /// The storm catches whoever is last: the climb ends there.
  Future<void> _settle(SummitClimbState s) async {
    var out = s;
    if (!out.finished &&
        out.storm >= out.step - SummitClimbRules.ropeSpan &&
        out.phase == SummitPhase.question) {
      out = out.copyWith(phase: SummitPhase.stormed);
    }
    state = AsyncData(out);
    if (out.finished) await _finish(out);
  }

  /// At a camp: your vote. Once every vote is in, the gear with the most
  /// votes wins.
  void vote(SummitGear gear) {
    final s = state.value;
    if (s == null ||
        s.phase != SummitPhase.camp ||
        s.gear != null ||
        s.votes.containsKey(SummitClimbState.you)) {
      return;
    }
    final voted = s.copyWith(votes: {...s.votes, SummitClimbState.you: gear});
    state = AsyncData(voted.waiting ? voted : _geared(voted));
  }

  /// The team's gear: the most votes; a tie goes the host's way (yours
  /// when you play with computer classmates).
  SummitClimbState _geared(SummitClimbState s) {
    final tally = <SummitGear, int>{};
    for (final g in s.votes.values) {
      tally[g] = (tally[g] ?? 0) + 1;
    }
    final top = tally.values.reduce(math.max);
    final tied = [
      for (final MapEntry(:key, :value) in tally.entries)
        if (value == top) key,
    ];
    final host = s.votes[s.hostId];
    final mine = s.votes[SummitClimbState.you];
    final winner = tied.length == 1
        ? tied.single
        : tied.contains(host)
        ? host!
        : tied.contains(mine)
        ? mine!
        : tied.first;
    final geared = switch (winner) {
      SummitGear.rope => s.copyWith(
        rope: math.min(
          SummitClimbRules.rope,
          s.rope + SummitClimbRules.gearRope,
        ),
      ),
      SummitGear.lantern => s.copyWith(lantern: true),
      SummitGear.tent => s.copyWith(
        storm:
            s.storm -
            SummitClimbRules.gearTentQuestions *
                SummitClimbRules.stormPerQuestion,
      ),
    };
    return geared.copyWith(gear: () => winner);
  }

  /// Leaves camp, once the gear is chosen: the next leg's first question.
  void leaveCamp() {
    final s = state.value;
    if (s == null || s.phase != SummitPhase.camp || s.gear == null) return;
    state = AsyncData(
      _draw(s.copyWith(news: SummitNews.none), SummitAsk.climb),
    );
  }

  Future<void> _finish(SummitClimbState s) async {
    unawaited(bankMisses(ref, quizId, s.missed.map((m) => m.question)));
    try {
      if (s.studyPoints > 0) {
        await ref
            .read(walletRepositoryProvider)
            .earn(studyPoints: s.studyPoints, xp: s.xp);
        ref.invalidate(walletProvider);
      }
      if (!ref.mounted) return;
      state = AsyncData(s.copyWith(saved: true));
    } on RepositoryException {
      if (!ref.mounted) return;
      state = AsyncData(s.copyWith(saveFailed: true));
    }
  }

  /// Climbs again from Base.
  void restart() => ref.invalidateSelf();
}

final summitClimbControllerProvider = AsyncNotifierProvider.autoDispose
    .family<SummitClimbController, SummitClimbState, String>(
      SummitClimbController.new,
    );
