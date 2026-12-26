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

/// Who slipped and hangs on the rope: you, or a classmate.
final class SummitSlip {
  const SummitSlip.you() : mate = null;
  const SummitSlip.mate(SummitMate this.mate);

  final SummitMate? mate;
  bool get isYou => mate == null;
  String get label => mate?.label ?? 'You';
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
    this.hidden = const {},
    this.clues = const [],
    this.suggestion,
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

  /// The quiz's questions, shuffled; drawn in turn, again from the top if
  /// the climb needs more.
  final List<Question> deck;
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

  /// How each classmate answered the question, and when (in seconds) they
  /// lock it in.
  final Map<SummitMate, bool> mateRight;
  final Map<SummitMate, int> mateAnsweredAt;

  /// Options the Lantern took away.
  final Set<int> hidden;

  /// The rope clue's pieces: whose, and the option it rules out.
  final List<(String, int)> clues;

  /// The team's suggestion once asked: who, and the option.
  final (SummitMate, int)? suggestion;

  /// The leg the team was last asked on, and the leg a classmate last
  /// slipped on.
  final int askedLeg;
  final int mateSlipLeg;

  /// The Lantern lights the next question.
  final bool lantern;

  /// At a camp: each climber's vote ("You" and the classmates), and the
  /// gear the team took.
  final Map<String, SummitGear> votes;
  final SummitGear? gear;

  final SummitNews news;

  /// Who the news is by (who slipped, who pulled) and, for a pull, who
  /// was pulled.
  final String? newsWho;
  final String? newsAbout;

  /// Questions asked, and the ones you got right.
  final int asked;
  final int right;
  final Map<SummitMate, int> mateRightCount;

  /// Classmates you pulled up, and those each classmate pulled up.
  final int rescues;
  final Map<SummitMate, int> mateRescues;
  final List<MissedQuestion> missed;
  final bool saved;
  final bool saveFailed;

  Question get question => deck[(drawn - 1) % deck.length];

  int get leg => math.min(step ~/ SummitClimbRules.stepsPerLeg, 3);

  /// The team's place on the mountain in legs, for the mountain.
  double get height => step / SummitClimbRules.stepsPerLeg;

  /// The storm in legs.
  double get stormHeight => storm / SummitClimbRules.stepsPerLeg;

  bool get answered => picked != noPick || timedOut;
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

  /// Whether [mate] has locked in their answer.
  bool mateAnswered(SummitMate mate) =>
      answered || elapsed >= (mateAnsweredAt[mate] ?? 0);

  /// The rope clue's pieces shared so far: yours and Mika's at once,
  /// Jun's a moment later.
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
    Map<SummitMate, bool>? mateRight,
    Map<SummitMate, int>? mateAnsweredAt,
    Set<int>? hidden,
    List<(String, int)>? clues,
    (SummitMate, int)? Function()? suggestion,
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
    Map<SummitMate, int>? mateRightCount,
    int? rescues,
    Map<SummitMate, int>? mateRescues,
    List<MissedQuestion>? missed,
    bool? saved,
    bool? saveFailed,
  }) => SummitClimbState(
    deck: deck,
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
    hidden: hidden ?? this.hidden,
    clues: clues ?? this.clues,
    suggestion: suggestion != null ? suggestion() : this.suggestion,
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
/// clock with [tick] and moves on with [next] after showing an answer; at a
/// camp [vote] picks the gear and [leaveCamp] climbs on. At the end the
/// missed questions go to the Mistake Bank and the study points are added.
class SummitClimbController extends AsyncNotifier<SummitClimbState> {
  SummitClimbController(this.quizId);

  final String quizId;

  SummitDice get _dice => ref.read(summitDiceProvider);

  @override
  Future<SummitClimbState> build() async {
    final questions = await ref
        .watch(quizRepositoryProvider)
        .fetchQuestions(quizId);
    final playable = [
      for (final q in questions)
        if (q.options.length >= 2) q,
    ];
    // Shuffled with the dice, so a test's dice give a known order.
    final deck = [...playable];
    for (var i = deck.length - 1; i > 0; i--) {
      final j = _dice.below(i + 1);
      final t = deck[i];
      deck[i] = deck[j];
      deck[j] = t;
    }
    final start = SummitClimbState(deck: deck);
    if (deck.isEmpty) return start;
    return _draw(start, SummitAsk.climb);
  }

  SummitClimbState? get _playing {
    final climb = state.value;
    if (climb == null || climb.finished || climb.deck.isEmpty) return null;
    return climb;
  }

  /// The next question from the deck, as [ask].
  SummitClimbState _draw(SummitClimbState s, SummitAsk ask) {
    final drawn = s.drawn + 1;
    final q = s.deck[(drawn - 1) % s.deck.length];
    final seconds = ask == SummitAsk.pull
        ? SummitClimbRules.pullSeconds
        : SummitClimbRules.secondsPerQuestion;
    final right = {
      for (final m in SummitMate.values) m: _dice.chance(m.accuracy),
    };
    final at = {
      for (final m in SummitMate.values) m: 2 + _dice.below(seconds ~/ 2),
    };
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
    final clues = clueAsk
        ? [
            for (final (i, who) in const ['You', 'Mika', 'Jun'].indexed)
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
      hidden: hidden,
      clues: clues,
      suggestion: () => null,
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

  /// One second passes; at zero the question counts as missed.
  void tick() {
    final s = _playing;
    if (s == null || s.phase != SummitPhase.question || s.answered) return;
    final left = s.secondsLeft - 1;
    final next = s.copyWith(
      secondsLeft: math.max(0, left),
      elapsed: s.elapsed + 1,
    );
    state = AsyncData(left > 0 ? next : _scored(next.copyWith(timedOut: true)));
  }

  /// Tallies an answered question: who got it right, and what you missed.
  SummitClimbState _scored(SummitClimbState s) {
    final counts = {...s.mateRightCount};
    for (final m in SummitMate.values) {
      if (s.mateRight[m] ?? false) counts[m] = (counts[m] ?? 0) + 1;
    }
    final right = s.youRight;
    return s.copyWith(
      asked: s.asked + 1,
      right: right ? s.right + 1 : s.right,
      mateRightCount: counts,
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

  /// Asks the team (once a leg): the surest classmate suggests an answer,
  /// right as often as they usually are.
  void askTeam() {
    final s = _playing;
    if (s == null || !s.canAsk) return;
    const mate = SummitMate.mika;
    final q = s.question;
    final open = [
      for (var i = 0; i < q.options.length; i++)
        if (!s.hidden.contains(i) && i != q.correctIndex) i,
    ];
    final right = open.isEmpty || _dice.chance(mate.accuracy);
    final pick = right ? q.correctIndex : open[_dice.below(open.length)];
    state = AsyncData(
      s.copyWith(suggestion: () => (mate, pick), askedLeg: s.leg),
    );
  }

  /// After an answer: the climb moves on.
  Future<void> next() async {
    final s = _playing;
    if (s == null || s.phase != SummitPhase.question || !s.answered) return;
    final after = switch (s.ask) {
      SummitAsk.pull => _afterPull(s),
      SummitAsk.climb || SummitAsk.clue => _afterClimb(s),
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
    // A classmate who got it wrong may slip (once a leg).
    final leg = step ~/ SummitClimbRules.stepsPerLeg;
    if (s.mateSlipLeg != leg) {
      for (final m in SummitMate.values.reversed) {
        if (!(s.mateRight[m] ?? true) &&
            _dice.chance(SummitClimbRules.mateSlipChance)) {
          return _draw(
            climbed.copyWith(
              slip: () => SummitSlip.mate(m),
              mateSlipLeg: leg,
              news: SummitNews.mateSlipped,
              newsWho: () => m.label,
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
    // You pull, and so does the classmate still on the path: one right
    // answer is enough. Your own slip is yours to answer.
    final helper = slip?.mate == null
        ? null
        : SummitMate.values.firstWhere((m) => m != slip!.mate);
    final helped = helper != null && (s.mateRight[helper] ?? false);
    final pulled = s.youRight || helped;
    final mateRescues = {...s.mateRescues};
    if (!s.youRight && helped) {
      mateRescues[helper] = (mateRescues[helper] ?? 0) + 1;
    }
    final rope = pulled ? s.rope : s.rope - 1;
    final up = s.copyWith(
      slip: () => null,
      rope: rope,
      rescues: s.youRight && slip?.mate != null ? s.rescues + 1 : s.rescues,
      mateRescues: mateRescues,
      news: pulled ? SummitNews.pulledUp : SummitNews.ropeFrayed,
      newsWho: () => s.youRight || slip?.mate == null ? 'You' : helper?.label,
      newsAbout: () => slip?.label,
    );
    if (rope <= 0) return up.copyWith(phase: SummitPhase.snapped);
    final clue =
        s.step % SummitClimbRules.stepsPerLeg == SummitClimbRules.clueStep;
    return _draw(up, clue ? SummitAsk.clue : SummitAsk.climb);
  }

  SummitClimbState _camp(SummitClimbState s) => s.copyWith(
    phase: SummitPhase.camp,
    rope: math.min(SummitClimbRules.rope, s.rope + SummitClimbRules.campRope),
    storm:
        s.storm -
        SummitClimbRules.campStormBack * SummitClimbRules.stormPerQuestion,
    votes: {
      for (final m in SummitMate.values)
        m.label: SummitGear.values[_dice.below(SummitGear.values.length)],
    },
    gear: () => null,
    news: SummitNews.campReached,
  );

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

  /// At a camp: your vote. The gear with the most votes wins; a three-way
  /// split goes your way.
  void vote(SummitGear gear) {
    final s = state.value;
    if (s == null || s.phase != SummitPhase.camp || s.gear != null) return;
    final votes = {...s.votes, 'You': gear};
    final tally = <SummitGear, int>{};
    for (final g in votes.values) {
      tally[g] = (tally[g] ?? 0) + 1;
    }
    final top = tally.values.reduce(math.max);
    final winner = top > 1
        ? tally.entries.firstWhere((e) => e.value == top).key
        : gear;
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
    state = AsyncData(geared.copyWith(votes: votes, gear: () => winner));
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
