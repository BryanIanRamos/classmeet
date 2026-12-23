import 'dart:async';
import 'dart:math';

import '../models/rush_request.dart';
import '../models/rush_room.dart';
import '../repositories/repository_exception.dart';
import '../repositories/rush_room_repository.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'samples/people_samples.dart';
import 'samples/profile_samples.dart';
import 'samples/rush_samples.dart';

/// Waits [delay]; tests pass one that returns at once or on their signal.
typedef RushWait = Future<void> Function(Duration delay);

/// In-memory [RushRoomRepository] (D-36). The rooms live on this phone and
/// the other people are played by their [RushPersona]: an invited friend
/// answers after a few seconds (Bea declines), gets ready a moment later,
/// and a sample host starts once the student is ready. At the table a
/// person takes their time (past the limit they run out), answers right at
/// their own rate, and otherwise does what a computer would
/// ([RushRequest.suggested]); one drifts away until the host marks them
/// away and comes back later, one leaves. The empty scenario has no sample rooms and no
/// invites.
class FakeRushRoomRepository implements RushRoomRepository {
  FakeRushRoomRepository(
    this._config, {
    RushWait? wait,
    Random? random,
    MeOf? me,
  }) : _meOf = me ?? sampleMe,
       _wait = wait ?? _delayed,
       _random = random ?? Random() {
    if (_config.isEmpty) return;
    for (final room in sampleRushRooms) {
      _rooms[room.code] = room;
    }
    final invite = _rooms[sampleRushInviteCode]!;
    _invites.add(
      RushInvite(
        code: invite.code,
        fromId: invite.hostId,
        fromName: invite.host.name,
        quizTitle: invite.quizTitle,
        length: invite.length,
        game: invite.game,
      ),
    );
  }

  static Future<void> _delayed(Duration delay) => Future<void>.delayed(delay);

  final FakeConfig _config;

  /// The signed-in student, read on each call (D-46): their seat's name.
  final MeOf _meOf;
  final RushWait _wait;
  final Random _random;

  final Map<String, RushRoom> _rooms = {};
  final Map<String, List<StreamController<RushRoom>>> _watchers = {};
  final List<RushInvite> _invites = [];

  /// People who drifted away once; they answer again after coming back.
  final Set<String> _drifted = {};

  static String get _me => sampleUser.id;

  /// Room codes: no 0, O, 1 or I, which read alike.
  static const _codeLetters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const codeLength = 5;

  RushRoom _roomOf(String code) =>
      _rooms[code] ?? (throw RepositoryException('Unknown room: $code'));

  RushRoom _hostedRoomOf(String code) {
    final room = _roomOf(code);
    if (!room.iAmHost) {
      throw RepositoryException('Only the host can change room $code');
    }
    return room;
  }

  /// Saves [room] and tells everyone watching it.
  RushRoom _put(RushRoom room) {
    _rooms[room.code] = room;
    for (final watcher in [...?_watchers[room.code]]) {
      watcher.add(room);
    }
    return room;
  }

  RushRoom _withSeat(RushRoom room, String id, RushSeat? Function(RushSeat) f) {
    final seats = <RushSeat>[];
    for (final seat in room.seats) {
      if (seat.id != id) {
        seats.add(seat);
        continue;
      }
      final next = f(seat);
      if (next != null) seats.add(next);
    }
    return room.copyWith(seats: seats);
  }

  String _newCode() {
    while (true) {
      final code = String.fromCharCodes([
        for (var i = 0; i < codeLength; i++)
          _codeLetters.codeUnitAt(_random.nextInt(_codeLetters.length)),
      ]);
      if (!_rooms.containsKey(code)) return code;
    }
  }

  RushSeat get _mySeat => RushSeat(
    id: _me,
    name: _meOf().username,
    state: RushSeatState.joined,
    isMe: true,
  );

  @override
  Future<RushRoom> createRoom({
    required String quizId,
    required String quizTitle,
    required RushLength length,
    RoomGame game = RoomGame.semesterRush,
  }) => _config.answer(
    'createRoom',
    () => _put(
      RushRoom(
        code: _newCode(),
        quizId: quizId,
        quizTitle: quizTitle,
        length: length,
        hostId: _me,
        seats: [_mySeat.copyWith(state: RushSeatState.ready)],
        game: game,
      ),
    ),
  );

  @override
  Future<RushRoom> joinRoom(String code) => _config.answer('joinRoom', () {
    final room = _rooms[code];
    if (room == null || room.status != RushRoomStatus.open) {
      throw RepositoryException('No open room $code');
    }
    _invites.removeWhere((invite) => invite.code == code);
    final mine = room.me;
    if (mine != null && mine.state.isIn) return room;
    if (mine == null && room.isFull) {
      throw RepositoryException('Room $code is full');
    }
    return _put(
      mine == null
          ? room.copyWith(seats: [...room.seats, _mySeat])
          : _withSeat(
              room,
              _me,
              (s) => s.copyWith(state: RushSeatState.joined),
            ),
    );
  });

  @override
  Stream<RushRoom> watchRoom(String code) {
    late final StreamController<RushRoom> watcher;
    watcher = StreamController<RushRoom>(
      onListen: () async {
        try {
          await _config.answer('watchRoom', () => _roomOf(code));
        } on RepositoryException catch (error) {
          watcher.addError(error);
          await watcher.close();
          return;
        }
        if (watcher.isClosed) return;
        // The room as it is now, and from now on every change.
        (_watchers[code] ??= []).add(watcher);
        watcher.add(_rooms[code]!);
      },
      onCancel: () => _watchers[code]?.remove(watcher),
    );
    return watcher.stream;
  }

  @override
  Future<RushRoom> invite(String code, String personId) =>
      _config.answer('invite', () {
        final room = _hostedRoomOf(code);
        final person =
            samplePersonOf(personId) ??
            (throw RepositoryException('Unknown person: $personId'));
        final seat = room.seatOf(personId);
        if (seat != null &&
            (seat.state.isIn || seat.state == RushSeatState.invited)) {
          return room;
        }
        if (room.isFull) throw RepositoryException('Room $code is full');
        final invited = RushSeat(
          id: personId,
          name: person.name,
          state: RushSeatState.invited,
        );
        final next = _put(
          seat == null
              ? room.copyWith(seats: [...room.seats, invited])
              : _withSeat(room, personId, (_) => invited),
        );
        unawaited(_answerInvite(code, personId));
        return next;
      });

  /// The invited person answers, then gets ready.
  Future<void> _answerInvite(String code, String personId) async {
    final persona = rushPersonaOf(personId);
    await _wait(Duration(seconds: persona.answerSeconds));
    if (!_still(code, personId, RushSeatState.invited)) return;
    _put(
      _withSeat(
        _rooms[code]!,
        personId,
        (s) => s.copyWith(
          state: persona.accepts
              ? RushSeatState.joined
              : RushSeatState.declined,
        ),
      ),
    );
    if (!persona.accepts) return;
    await _getsReady(code, personId);
  }

  /// A person who joined gets ready after their [RushPersona.readySeconds];
  /// a sample host then starts when everyone is.
  Future<void> _getsReady(String code, String personId) async {
    final persona = rushPersonaOf(personId);
    await _wait(Duration(seconds: persona.readySeconds));
    if (!_still(code, personId, RushSeatState.joined)) return;
    final next = _put(
      _withSeat(
        _rooms[code]!,
        personId,
        (s) => s.copyWith(state: RushSeatState.ready),
      ),
    );
    if (next.canStart && !next.iAmHost) unawaited(_hostStarts(code));
  }

  /// Whether [personId] still sits in the open room [code] as [state].
  bool _still(String code, String personId, RushSeatState state) {
    final room = _rooms[code];
    return room != null &&
        room.status == RushRoomStatus.open &&
        room.seatOf(personId)?.state == state;
  }

  @override
  Future<RushRoom> addComputer(String code, RushLevel level) =>
      _config.answer('addComputer', () {
        final room = _hostedRoomOf(code);
        if (!room.game.allowsComputers) {
          throw RepositoryException('${room.game.label} has no computers');
        }
        if (room.isFull) throw RepositoryException('Room $code is full');
        final firstNames = {
          for (final seat in room.seats) seat.name.split(' ').first,
        };
        final name = sampleRushComputerNames.firstWhere(
          (n) => !firstNames.contains(n),
          orElse: () => 'Classmate ${room.seats.length + 1}',
        );
        var n = 1;
        while (room.seatOf('computer-$n') != null) {
          n++;
        }
        return _put(
          room.copyWith(
            seats: [
              ...room.seats,
              RushSeat(
                id: 'computer-$n',
                name: name,
                state: RushSeatState.ready,
                level: level,
              ),
            ],
          ),
        );
      });

  @override
  Future<RushRoom> removeSeat(String code, String seatId) =>
      _config.answer('removeSeat', () {
        final room = _hostedRoomOf(code);
        if (seatId == room.hostId) return room;
        if (room.seatOf(seatId) == null) {
          throw RepositoryException('No seat $seatId in room $code');
        }
        return _put(_withSeat(room, seatId, (_) => null));
      });

  @override
  Future<RushRoom> setLength(String code, RushLength length) => _config.answer(
    'setLength',
    () => _put(_hostedRoomOf(code).copyWith(length: length)),
  );

  @override
  Future<RushRoom> setReady(String code, {required bool ready}) =>
      _config.answer('setReady', () {
        final room = _roomOf(code);
        final mine = room.me;
        if (mine == null || !mine.state.isIn) {
          throw RepositoryException('Not in room $code');
        }
        if (room.iAmHost || room.status != RushRoomStatus.open) return room;
        final next = _put(
          _withSeat(
            room,
            _me,
            (s) => s.copyWith(
              state: ready ? RushSeatState.ready : RushSeatState.joined,
            ),
          ),
        );
        if (next.canStart) unawaited(_hostStarts(code));
        return next;
      });

  /// A sample host starts once everyone is ready, unless someone stops
  /// being ready first.
  Future<void> _hostStarts(String code) async {
    await _wait(const Duration(seconds: sampleRushHostStartSeconds));
    final room = _rooms[code];
    if (room == null || !room.canStart || room.iAmHost) return;
    _put(_started(room));
  }

  RushRoom _started(RushRoom room) => room.copyWith(
    status: RushRoomStatus.playing,
    seats: [
      for (final seat in room.players)
        seat.copyWith(state: RushSeatState.playing),
    ],
  );

  @override
  Future<void> leave(String code) => _config.answer('leave', () {
    final room = _roomOf(code);
    if (room.me == null) return;
    if (room.iAmHost && room.status == RushRoomStatus.open) {
      _put(room.copyWith(status: RushRoomStatus.closed));
      return;
    }
    _put(_withSeat(room, _me, (s) => s.copyWith(state: RushSeatState.left)));
  });

  @override
  Future<RushRoom> start(String code) => _config.answer('start', () {
    final room = _hostedRoomOf(code);
    if (!room.canStart) {
      throw RepositoryException('Room $code is not ready to start');
    }
    return _put(_started(room));
  });

  @override
  Future<List<RushInvite>> fetchInvites() =>
      _config.answerList('fetchInvites', () => _invites.reversed.toList());

  @override
  Future<void> declineInvite(String code) =>
      _config.answer('declineInvite', () {
        _invites.removeWhere((invite) => invite.code == code);
      });

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    final id = request.playerId;
    final seat = (await _config.answer(
      'request',
      () => _roomOf(code),
    )).seatOf(id);
    if (seat == null ||
        seat.isComputer ||
        seat.isMe ||
        seat.state != RushSeatState.playing) {
      return null;
    }
    final persona = rushPersonaOf(id);
    final leaves = persona.leavesAtRound;
    if (leaves != null && request.round >= leaves) {
      _put(
        _withSeat(
          _rooms[code]!,
          id,
          (s) => s.copyWith(state: RushSeatState.left),
        ),
      );
      return null;
    }
    final drifts = persona.driftsAtRound;
    if (drifts != null && request.round >= drifts && !_drifted.contains(id)) {
      await _wait(request.limit);
      return null;
    }
    final took = Duration(
      seconds:
          persona.minSeconds +
          _random.nextInt(persona.maxSeconds - persona.minSeconds + 1),
    );
    if (took > request.limit) {
      await _wait(request.limit);
      return null;
    }
    await _wait(took);
    if (_rooms[code]?.seatOf(id)?.state != RushSeatState.playing) return null;
    return _replyOf(persona, request).withTook(took);
  }

  RushReply _replyOf(RushPersona persona, RushRequest request) {
    final options = request.options;
    switch (request.kind) {
      case RushRequestKind.answer:
        final chance = (persona.accuracy + _shiftOf(request.difficulty)).clamp(
          0.05,
          0.95,
        );
        final right = _random.nextDouble() < chance;
        if (request.typed) {
          return RushReply(
            text: right ? request.rightText : sampleRushWrongText,
          );
        }
        final correct = request.correctOption ?? 0;
        final wrong = [
          for (var i = 0; i < options.length; i++)
            if (i != correct) i,
        ];
        return RushReply(
          option: right || wrong.isEmpty
              ? correct
              : wrong[_random.nextInt(wrong.length)],
        );
      case RushRequestKind.turn || RushRequestKind.pick:
        return request.suggested ??
            RushReply(
              choice: options.isEmpty
                  ? null
                  : options[_random.nextInt(options.length)],
            );
      case RushRequestKind.shop:
        return request.suggested ?? const RushReply();
    }
  }

  /// A person answers a bit more often right on Easy and less on Hard, as
  /// computer classmates do.
  static double _shiftOf(String? difficulty) => switch (difficulty) {
    'easy' => 0.05,
    'hard' => -0.10,
    _ => 0,
  };

  @override
  Future<RushRoom> setAway(
    String code,
    String playerId, {
    required bool away,
  }) => _config.answer('setAway', () {
    final room = _roomOf(code);
    final seat =
        room.seatOf(playerId) ??
        (throw RepositoryException('No seat $playerId in room $code'));
    if (room.status != RushRoomStatus.playing ||
        (seat.state != RushSeatState.playing &&
            seat.state != RushSeatState.away)) {
      return room;
    }
    final next = _put(
      _withSeat(
        room,
        playerId,
        (s) => s.copyWith(
          state: away ? RushSeatState.away : RushSeatState.playing,
        ),
      ),
    );
    if (away && !seat.isMe && !seat.isComputer) {
      _drifted.add(playerId);
      unawaited(_comesBack(code, playerId));
    }
    return next;
  });

  /// A person marked away is back after a while.
  Future<void> _comesBack(String code, String playerId) async {
    await _wait(const Duration(seconds: sampleRushBackSeconds));
    final room = _rooms[code];
    if (room == null ||
        room.status != RushRoomStatus.playing ||
        room.seatOf(playerId)?.state != RushSeatState.away) {
      return;
    }
    _put(
      _withSeat(
        room,
        playerId,
        (s) => s.copyWith(state: RushSeatState.playing),
      ),
    );
  }

  @override
  Future<RushRoom> finish(String code) => _config.answer(
    'finish',
    () => _put(_roomOf(code).copyWith(status: RushRoomStatus.finished)),
  );

  @override
  Future<RushRoom> playAgain(String code) => _config.answer('playAgain', () {
    final room = _roomOf(code);
    final mine = room.me;
    if (room.status == RushRoomStatus.closed ||
        mine == null ||
        !mine.state.isIn) {
      throw RepositoryException('Room $code is closed to you');
    }
    if (room.status == RushRoomStatus.open) return room;
    if (room.status == RushRoomStatus.playing) {
      throw RepositoryException('Room $code is playing');
    }
    final next = _put(
      room.copyWith(
        status: RushRoomStatus.open,
        seats: [
          for (final seat in room.players)
            seat.copyWith(
              state: seat.isComputer || seat.id == room.hostId
                  ? RushSeatState.ready
                  : RushSeatState.joined,
            ),
        ],
      ),
    );
    for (final seat in next.seats) {
      if (seat.state == RushSeatState.joined && !seat.isMe) {
        unawaited(_getsReady(code, seat.id));
      }
    }
    return next;
  });
}
