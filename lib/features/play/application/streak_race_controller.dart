import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/quiz.dart';
import '../../../data/models/rush_request.dart';
import '../../../data/models/rush_room.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/rush_room_repository.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'missed_answer.dart';
import 'streak_run_controller.dart';

/// How a racer did on the question on screen (D-37).
enum RaceMark {
  /// Still answering.
  pending,
  right,
  wrong,

  /// No answer before the clock ran out.
  timedOut,
}

/// Someone in a Streak Run race (D-37): the user or a person of the room,
/// with a run of their own by the Streak Run rules ([StreakRunRules]).
final class StreakRacer {
  const StreakRacer({
    required this.id,
    required this.name,
    this.isMe = false,
    this.lives = StreakRunRules.lives,
    this.combo = 0,
    this.bestCombo = 0,
    this.score = 0,
    this.rightAnswers = 0,
    this.left = false,
  });

  /// Their seat's id.
  final String id;

  /// "You" for the user.
  final String name;
  final bool isMe;
  final int lives;
  final int combo;
  final int bestCombo;
  final int score;
  final int rightAnswers;

  /// They left the room during the race.
  final bool left;

  /// Out of the race: no lives left, or gone.
  bool get isOut => lives == 0 || left;

  /// After [mark] on a question: a right answer adds to the combo and
  /// scores ([StreakRunRules.pointsFor]); a wrong one, or none in time,
  /// costs a life and the combo.
  StreakRacer after(RaceMark mark) {
    switch (mark) {
      case RaceMark.pending:
        return this;
      case RaceMark.right:
        final next = combo + 1;
        return _copy(
          combo: next,
          bestCombo: max(bestCombo, next),
          score: score + StreakRunRules.pointsFor(next),
          rightAnswers: rightAnswers + 1,
        );
      case RaceMark.wrong || RaceMark.timedOut:
        return _copy(lives: max(lives - 1, 0), combo: 0);
    }
  }

  StreakRacer leaving() => _copy(left: true);

  StreakRacer _copy({
    int? lives,
    int? combo,
    int? bestCombo,
    int? score,
    int? rightAnswers,
    bool? left,
  }) => StreakRacer(
    id: id,
    name: name,
    isMe: isMe,
    lives: lives ?? this.lives,
    combo: combo ?? this.combo,
    bestCombo: bestCombo ?? this.bestCombo,
    score: score ?? this.score,
    rightAnswers: rightAnswers ?? this.rightAnswers,
    left: left ?? this.left,
  );
}

/// Where a Streak Run race stands (D-37): the question everyone is on, its
/// clock, how each racer still in did on it, and everyone's run; then,
/// once [finished], the standings and the user's results.
final class StreakRaceState {
  const StreakRaceState({
    required this.questions,
    required this.racers,
    required this.previousBest,
    this.index = 0,
    this.secondsLeft = StreakRunRules.secondsPerQuestion,
    this.marks = const {},
    this.picked = noPick,
    this.missed = const [],
    this.finished = false,
    this.best,
    this.saveFailed = false,
  });

  /// [picked] before the user's answer.
  static const noPick = -1;

  final List<Question> questions;

  /// Everyone in the race, in seat order (the host first).
  final List<StreakRacer> racers;

  /// The user's best Streak Run score before the race.
  final int previousBest;
  final int index;
  final int secondsLeft;

  /// The racers still in when the question came, and how they did on it.
  final Map<String, RaceMark> marks;

  /// The option the user tapped, or [noPick].
  final int picked;

  /// The questions the user answered wrong or let run out, in order, with
  /// what they picked.
  final List<MissedQuestion> missed;
  final bool finished;

  /// The user's best score after the race was saved; null until then.
  final int? best;

  /// Saving the score or adding the points failed.
  final bool saveFailed;

  Question get question => questions[index];

  StreakRacer get me => racers.firstWhere((racer) => racer.isMe);

  /// The user's mark on the question; null when they were out before it.
  RaceMark? get myMark => marks[me.id];

  /// The user is out and watches the others race on.
  bool get watching => !finished && myMark == null;

  /// Everyone still in has answered or run out of time.
  bool get questionDone => !marks.containsValue(RaceMark.pending);

  /// The others still answering the question, in seat order.
  List<StreakRacer> get waitingFor => [
    for (final racer in racers)
      if (!racer.isMe && marks[racer.id] == RaceMark.pending) racer,
  ];

  /// The race ends after this question: everyone is out, or it was the
  /// last one.
  bool get endsHere =>
      racers.every((racer) => racer.isOut) || index + 1 >= questions.length;

  /// Best first: the score, then the lives left and the right answers;
  /// those who left come last.
  static int compare(StreakRacer a, StreakRacer b) {
    if (a.left != b.left) return a.left ? 1 : -1;
    if (a.score != b.score) return b.score.compareTo(a.score);
    if (a.lives != b.lives) return b.lives.compareTo(a.lives);
    return b.rightAnswers.compareTo(a.rightAnswers);
  }

  /// The racers best first; a tie keeps the seat order.
  List<StreakRacer> get standings {
    final seats = {for (var i = 0; i < racers.length; i++) racers[i].id: i};
    return [...racers]..sort((a, b) {
      final order = compare(a, b);
      return order != 0 ? order : seats[a.id]!.compareTo(seats[b.id]!);
    });
  }

  /// 1 for the best; racers tied share a place.
  int placeOf(StreakRacer racer) =>
      1 + racers.where((other) => compare(other, racer) < 0).length;

  int get xp => me.score ~/ StreakRunRules.pointsPerXp;
  int get studyPoints => xp ~/ StreakRunRules.xpPerStudyPoint;

  StreakRaceState copyWith({
    List<StreakRacer>? racers,
    int? index,
    int? secondsLeft,
    Map<String, RaceMark>? marks,
    int? picked,
    List<MissedQuestion>? missed,
    bool? finished,
    int? best,
    bool? saveFailed,
  }) => StreakRaceState(
    questions: questions,
    racers: racers ?? this.racers,
    previousBest: previousBest,
    index: index ?? this.index,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    marks: marks ?? this.marks,
    picked: picked ?? this.picked,
    missed: missed ?? this.missed,
    finished: finished ?? this.finished,
    best: best ?? this.best,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// Runs a Streak Run race in the room [code] (D-37): everyone in the room
/// answers the same questions at once, each with the run's clock, lives
/// and combo, and no power-ups (INC-109). The highest score when everyone
/// is out of lives or the questions end wins.
///
/// As in a Semester Rush match online (D-36), this phone runs the race:
/// the others' answers come as replies to requests through the
/// [RushRoomRepository], each with the question's time; no reply in time
/// costs a life, and someone who leaves the room is out. The screen drives
/// the clock with [tick] and moves on with [next] once the question is
/// done. A user out of lives watches the others to the end. At the end the
/// user's score is saved as a Streak Run and its XP turned into study
/// points; [playAgain] opens the room again.
class StreakRaceController extends AsyncNotifier<StreakRaceState> {
  StreakRaceController(this.code);

  final String code;

  late RushRoomRepository _rooms;

  /// The room's quiz.
  var _quizId = '';

  /// The question last put to the others.
  int? _asked;

  @override
  Future<StreakRaceState> build() async {
    _asked = null;
    _rooms = ref.watch(rushRoomRepositoryProvider);
    final room = await _rooms.watchRoom(code).first;
    _quizId = room.quizId;
    if (room.me == null) {
      throw RepositoryException('Not a player in room $code');
    }
    final results = await Future.wait<Object>([
      ref.watch(quizRepositoryProvider).fetchQuestions(room.quizId),
      ref.watch(gameRepositoryProvider).fetchStreakRunBest(),
    ]);
    final racers = [
      for (final seat in room.players)
        StreakRacer(
          id: seat.id,
          name: seat.isMe ? 'You' : seat.name,
          isMe: seat.isMe,
        ),
    ];
    final watch = _rooms.watchRoom(code).listen(_onRoom, onError: (_) {});
    ref.onDispose(watch.cancel);
    // The others hear each question as it comes, the first one included.
    listenSelf((_, next) {
      final race = next.value;
      if (race != null) _askOthers(race);
    });
    return StreakRaceState(
      questions: (results[0] as List<Question>)
          .take(StreakRunRules.maxQuestions)
          .toList(),
      racers: racers,
      previousBest: results[1] as int,
      marks: {for (final racer in racers) racer.id: RaceMark.pending},
    );
  }

  StreakRaceState? get _playing {
    final race = state.value;
    if (race == null || race.finished || race.questions.isEmpty) return null;
    return race;
  }

  void _put(StreakRaceState race) => state = AsyncData(race);

  /// The user answers with option [option].
  void answer(int option) {
    final race = _playing;
    if (race == null || race.myMark != RaceMark.pending) return;
    final q = race.question;
    if (option < 0 || option >= q.options.length) return;
    _put(
      _marked(
        race.copyWith(picked: option),
        race.me.id,
        option == q.correctIndex ? RaceMark.right : RaceMark.wrong,
      ),
    );
  }

  /// One second passes; at zero whoever has not answered missed it.
  void tick() {
    final race = _playing;
    if (race == null || race.questionDone) return;
    final left = race.secondsLeft - 1;
    if (left > 0) {
      _put(race.copyWith(secondsLeft: left));
      return;
    }
    var next = race.copyWith(secondsLeft: 0);
    for (final MapEntry(:key, :value) in race.marks.entries) {
      if (value == RaceMark.pending) {
        next = _marked(next, key, RaceMark.timedOut);
      }
    }
    _put(next);
  }

  /// Once the question is done: the next one for those still in, or the
  /// results.
  Future<void> next() async {
    final race = _playing;
    if (race == null || !race.questionDone) return;
    if (race.endsHere) {
      await _finish(race);
      return;
    }
    _put(
      race.copyWith(
        index: race.index + 1,
        secondsLeft: StreakRunRules.secondsPerQuestion,
        picked: StreakRaceState.noPick,
        marks: {
          for (final racer in race.racers)
            if (!racer.isOut) racer.id: RaceMark.pending,
        },
      ),
    );
  }

  /// The user leaves the room in the middle of the race; the others race
  /// on, and the user gets no rewards.
  Future<void> leave() async {
    try {
      await _rooms.leave(code);
    } on RepositoryException {
      // They are leaving anyway.
    }
  }

  /// After the race: the room opens again with the same people (the page
  /// then goes back to it); false when it could not, as when it closed.
  Future<bool> playAgain() async {
    try {
      await _rooms.playAgain(code);
      return true;
    } on RepositoryException {
      return false;
    }
  }

  static String? _pickedText(StreakRaceState race) {
    final options = race.question.options;
    final picked = race.picked;
    return picked >= 0 && picked < options.length ? options[picked] : null;
  }

  StreakRaceState _marked(StreakRaceState race, String id, RaceMark mark) {
    final mine = race.me.id == id;
    return race.copyWith(
      racers: [
        for (final racer in race.racers)
          racer.id == id ? racer.after(mark) : racer,
      ],
      marks: {...race.marks, id: mark},
      missed: mine && mark != RaceMark.right
          ? [
              ...race.missed,
              MissedQuestion(
                race.question,
                given: mark == RaceMark.wrong ? _pickedText(race) : null,
              ),
            ]
          : null,
    );
  }

  void _askOthers(StreakRaceState race) {
    if (race.finished || race.questions.isEmpty || _asked == race.index) {
      return;
    }
    _asked = race.index;
    for (final racer in race.racers) {
      if (racer.isMe || race.marks[racer.id] != RaceMark.pending) continue;
      unawaited(_ask(racer.id, race.index, race.question));
    }
  }

  /// Puts question [index] to [id] and marks their reply, if it is still
  /// that question and they have not run out of time.
  Future<void> _ask(String id, int index, Question q) async {
    RushReply? reply;
    try {
      reply = await _rooms.request(
        code,
        RushRequest(
          playerId: id,
          kind: RushRequestKind.answer,
          round: index + 1,
          limit: const Duration(seconds: StreakRunRules.secondsPerQuestion),
          options: q.options,
          correctOption: q.correctIndex,
        ),
      );
    } on RepositoryException {
      reply = null;
    }
    var gone = false;
    if (reply == null && ref.mounted) {
      try {
        final seat = (await _rooms.watchRoom(code).first).seatOf(id);
        gone = seat == null || seat.state == RushSeatState.left;
      } on RepositoryException {
        // Counted as no answer.
      }
    }
    if (!ref.mounted) return;
    final race = _playing;
    if (race == null ||
        race.index != index ||
        race.marks[id] != RaceMark.pending) {
      return;
    }
    if (gone) {
      _put(_withLeft(race, id));
      return;
    }
    final option = reply?.option;
    _put(
      _marked(
        race,
        id,
        option == null
            ? RaceMark.timedOut
            : option == q.correctIndex
            ? RaceMark.right
            : RaceMark.wrong,
      ),
    );
  }

  void _onRoom(RushRoom room) {
    final race = _playing;
    if (race == null) return;
    var now = race;
    for (final seat in room.seats) {
      if (seat.isMe || seat.state != RushSeatState.left) continue;
      final racer = now.racers.where((r) => r.id == seat.id).firstOrNull;
      if (racer == null || racer.left) continue;
      now = _withLeft(now, seat.id);
    }
    if (!identical(now, race)) _put(now);
  }

  /// [id] left: out of the race, and no longer awaited on the question.
  StreakRaceState _withLeft(StreakRaceState race, String id) => race.copyWith(
    racers: [
      for (final racer in race.racers) racer.id == id ? racer.leaving() : racer,
    ],
    marks: race.marks[id] == RaceMark.pending
        ? ({...race.marks}..remove(id))
        : null,
  );

  Future<void> _finish(StreakRaceState race) async {
    final done = race.copyWith(finished: true);
    _put(done);
    unawaited(bankMisses(ref, _quizId, done.missed.map((m) => m.question)));
    unawaited(_rooms.finish(code).then<void>((_) {}, onError: (_) {}));
    try {
      final best = await ref
          .read(gameRepositoryProvider)
          .saveStreakRunScore(done.me.score);
      if (done.xp > 0) {
        await ref
            .read(walletRepositoryProvider)
            .earn(studyPoints: done.studyPoints, xp: done.xp);
        ref.invalidate(walletProvider);
      }
      if (!ref.mounted) return;
      _put(done.copyWith(best: best));
    } on RepositoryException {
      if (!ref.mounted) return;
      _put(done.copyWith(saveFailed: true));
    }
  }
}

final streakRaceControllerProvider = AsyncNotifierProvider.autoDispose
    .family<StreakRaceController, StreakRaceState, String>(
      StreakRaceController.new,
    );
