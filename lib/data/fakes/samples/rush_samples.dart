import '../../models/rush_room.dart';
import 'quiz_samples.dart';

/// How a person of the sample world plays Semester Rush online (D-36),
/// until real phones can join: whether they take an invite and how soon,
/// how often they answer right, how long they take, and whether they drift
/// away or leave during a match.
typedef RushPersona = ({
  /// Takes an invite (else declines it).
  bool accepts,

  /// Seconds before they answer an invite, and then before they are ready.
  int answerSeconds,
  int readySeconds,

  /// Their chance of a right answer on Medium (the rules adjust it for
  /// Easy and Hard, as for computer classmates).
  double accuracy,

  /// Seconds they take to decide or answer, at least and at most; above a
  /// clock's limit they run out of time.
  int minSeconds,
  int maxSeconds,

  /// From this round on they stop answering for a while (Away), then come
  /// back a round later; null when they never do.
  int? driftsAtRound,

  /// They leave the match at this round; null when they stay.
  int? leavesAtRound,
});

/// The default for people with no persona of their own.
const RushPersona defaultRushPersona = (
  accepts: true,
  answerSeconds: 3,
  readySeconds: 2,
  accuracy: 0.7,
  minSeconds: 2,
  maxSeconds: 9,
  driftsAtRound: null,
  leavesAtRound: null,
);

/// The student's friends (CF8) and the classmates of the sample rooms.
/// Bea is away from her phone and declines; Jomar is slow and drifts away
/// in round 3; Eya leaves in round 5.
const Map<String, RushPersona> sampleRushPersonas = {
  'ara-dela-cruz': (
    accepts: true,
    answerSeconds: 2,
    readySeconds: 2,
    accuracy: 0.8,
    minSeconds: 2,
    maxSeconds: 8,
    driftsAtRound: null,
    leavesAtRound: null,
  ),
  'joshua-reyes': (
    accepts: true,
    answerSeconds: 3,
    readySeconds: 2,
    accuracy: 0.75,
    minSeconds: 3,
    maxSeconds: 10,
    driftsAtRound: null,
    leavesAtRound: null,
  ),
  'eya-santos': (
    accepts: true,
    answerSeconds: 4,
    readySeconds: 3,
    accuracy: 0.65,
    minSeconds: 2,
    maxSeconds: 9,
    driftsAtRound: null,
    leavesAtRound: 5,
  ),
  'jomar-villanueva': (
    accepts: true,
    answerSeconds: 5,
    readySeconds: 4,
    accuracy: 0.6,
    minSeconds: 5,
    maxSeconds: 16,
    driftsAtRound: 3,
    leavesAtRound: null,
  ),
  'bea-lim': (
    accepts: false,
    answerSeconds: 6,
    readySeconds: 0,
    accuracy: 0.7,
    minSeconds: 3,
    maxSeconds: 10,
    driftsAtRound: null,
    leavesAtRound: null,
  ),
  'mika-ramos': (
    accepts: true,
    answerSeconds: 2,
    readySeconds: 3,
    accuracy: 0.7,
    minSeconds: 2,
    maxSeconds: 8,
    driftsAtRound: null,
    leavesAtRound: null,
  ),
};

RushPersona rushPersonaOf(String personId) =>
    sampleRushPersonas[personId] ?? defaultRushPersona;

/// Names the fake gives computer classmates in a room, skipping any already
/// at the table.
const sampleRushComputerNames = ['Rafa', 'Lia', 'Theo', 'Nina', 'Juno'];

/// An open room the student can join by its code (Joshua hosts, Ara is
/// ready); once the student is ready, Joshua starts.
const sampleRushRoomCode = 'QZ7M4';

/// A room Ara invited the student to (the Play hub's rooms card).
const sampleRushInviteCode = 'HX4K9';

/// The sample rooms, as the fake opens them.
const sampleRushRooms = [
  RushRoom(
    code: sampleRushRoomCode,
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    hostId: 'joshua-reyes',
    seats: [
      RushSeat(
        id: 'joshua-reyes',
        name: 'Joshua Reyes',
        state: RushSeatState.ready,
      ),
      RushSeat(
        id: 'ara-dela-cruz',
        name: 'Ara Dela Cruz',
        state: RushSeatState.ready,
      ),
    ],
  ),
  RushRoom(
    code: sampleRushInviteCode,
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.full,
    hostId: 'ara-dela-cruz',
    seats: [
      RushSeat(
        id: 'ara-dela-cruz',
        name: 'Ara Dela Cruz',
        state: RushSeatState.ready,
      ),
      RushSeat(
        id: 'mika-ramos',
        name: 'Mika Ramos',
        state: RushSeatState.ready,
      ),
    ],
  ),
];

/// Seconds a sample host waits after everyone is ready before starting.
const sampleRushHostStartSeconds = 3;

/// Seconds a person marked away takes to come back.
const sampleRushBackSeconds = 30;

/// What a stand-in person types when they get a typed answer wrong.
const sampleRushWrongText = 'not sure';
