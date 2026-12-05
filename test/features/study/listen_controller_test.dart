import 'dart:async';

import 'package:classmeet/data/device/speech_engine.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/listen_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_helpers.dart';

/// Four sentences of 10 s each, 40 s in all, so the arithmetic is easy to
/// follow.
const _sentences = [
  TranscriptSentence(
    text: 'One.',
    start: Duration.zero,
    end: Duration(seconds: 10),
  ),
  TranscriptSentence(
    text: 'Two.',
    start: Duration(seconds: 10),
    end: Duration(seconds: 20),
  ),
  TranscriptSentence(
    text: 'Three.',
    start: Duration(seconds: 20),
    end: Duration(seconds: 30),
  ),
  TranscriptSentence(
    text: 'Four.',
    start: Duration(seconds: 30),
    end: Duration(seconds: 40),
  ),
];

const _transcript = Transcript(
  materialId: 'm',
  total: Duration(seconds: 40),
  sentences: _sentences,
);

final _listen = listenControllerProvider('m');

Duration _s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

/// A container whose reader answers [onTranscript] (the transcript above by
/// default).
ProviderContainer _container({
  Future<Transcript> Function(String id)? onTranscript,
  DevicePrefs? prefs,
  SpeechEngine? voice,
}) {
  final container = ProviderContainer(
    overrides: [
      if (prefs != null) devicePrefsProvider.overrideWithValue(prefs),
      if (voice != null) speechEngineProvider.overrideWithValue(voice),
      readerRepositoryProvider.overrideWithValue(
        TestReaderRepository(
          onTranscript: (id, _) =>
              onTranscript?.call(id) ?? Future.value(_transcript),
        ),
      ),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}

/// A container with the Listen controller open, counting how often its state
/// changes (a timer that keeps running makes it change).
class _Rig {
  _Rig({
    Future<Transcript> Function(String id)? onTranscript,
    DevicePrefs? prefs,
    SpeechEngine? voice,
  }) : c = _container(onTranscript: onTranscript, prefs: prefs, voice: voice) {
    sub = c.listen(_listen, (_, _) => changes++);
  }

  final ProviderContainer c;
  late final ProviderSubscription<ListenState> sub;
  int changes = 0;

  ListenController get controller => c.read(_listen.notifier);
  ListenState get state => c.read(_listen);

  /// Leaves the screen: the controller has no listener left and, once the
  /// zero-delay task of the scheduler has run, is disposed.
  Future<void> leave(WidgetTester tester) async {
    sub.close();
    await tester.pump(Duration.zero);
  }

  /// Lets time pass and checks that nothing moved: no timer is running.
  Future<void> expectQuiet(WidgetTester tester) async {
    final before = changes;
    await tester.pump(const Duration(seconds: 5));
    expect(changes, before, reason: 'a timer is still ticking');
    expect(tester.takeException(), isNull);
  }
}

/// A rig whose transcript has arrived.
Future<_Rig> _loaded(WidgetTester tester, {SpeechEngine? voice}) async {
  final rig = _Rig(voice: voice);
  await tester.pump();
  return rig;
}

/// A voice that says each sentence until the test calls [finish].
class _Voice implements SpeechEngine {
  /// Every sentence asked for, with its rate.
  final said = <(String, double)>[];
  final _pending = <Completer<void>>[];
  int stops = 0;

  /// When set, every [speak] fails with it.
  Object? failWith;

  @override
  bool get speaks => true;

  @override
  Future<void> speak(String text, {required double rate}) {
    said.add((text, rate));
    if (failWith case final error?) return Future.error(error);
    final done = Completer<void>();
    _pending.add(done);
    return done.future;
  }

  @override
  Future<void> stop() async => stops++;

  /// The voice finishes the [index]th sentence it was asked for (the latest
  /// by default).
  Future<void> finish(WidgetTester tester, [int? index]) async {
    _pending[index ?? _pending.length - 1].complete();
    await tester.pump();
  }
}

void main() {
  group('ListenController', () {
    group('with a voice (10.5)', () {
      testWidgets('says the sentence under the position at the speed', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller
          ..setSpeed(PlaybackSpeed.x15)
          ..play();
        expect(voice.said, [('One.', 1.5)]);
        rig.controller.pause();
      });

      testWidgets('waits before the next sentence until the voice is done', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller.play();
        await tester.pump(const Duration(seconds: 12));
        expect(rig.state.position, _s(10) - const Duration(milliseconds: 1));
        expect(rig.state.currentIndex, 0, reason: 'still on the first');
        expect(rig.state.playing, isTrue);

        await voice.finish(tester);
        expect(rig.state.position, _s(10));
        expect(voice.said.map((s) => s.$1), ['One.', 'Two.']);
        await tester.pump(const Duration(seconds: 1));
        expect(rig.state.position, _s(11));
        expect(rig.state.currentIndex, 1);
        rig.controller.pause();
      });

      testWidgets('jumps to the next sentence when the voice is quicker', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller.play();
        await tester.pump(const Duration(seconds: 3));
        await voice.finish(tester);
        expect(rig.state.position, _s(10));
        expect(voice.said.last.$1, 'Two.');
        rig.controller.pause();
      });

      testWidgets('the last sentence ends the playback when it is said', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller
          ..seek(_s(35))
          ..play();
        expect(voice.said.single.$1, 'Four.');
        await tester.pump(const Duration(seconds: 10));
        expect(rig.state.position, _s(40) - const Duration(milliseconds: 1));
        expect(rig.state.playing, isTrue);

        await voice.finish(tester);
        expect(rig.state.position, _s(40));
        expect(rig.state.playing, isFalse);
        await rig.expectQuiet(tester);
      });

      testWidgets('pause cuts the voice short; play says the sentence again', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller.play();
        await tester.pump(const Duration(seconds: 2));
        rig.controller.pause();
        expect(voice.stops, 1);

        // The cut sentence ending late changes nothing.
        await voice.finish(tester);
        expect(rig.state.position, _s(2));
        expect(voice.said, hasLength(1));
        await rig.expectQuiet(tester);

        rig.controller.play();
        expect(voice.said.map((s) => s.$1), ['One.', 'One.']);
        rig.controller.pause();
      });

      testWidgets('a seek while playing says the sentence it lands in', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller
          ..play()
          ..seek(_s(25));
        expect(voice.stops, 1);
        expect(voice.said.map((s) => s.$1), ['One.', 'Three.']);

        // The first sentence ending after the seek is ignored.
        await voice.finish(tester, 0);
        expect(rig.state.position, _s(25));
        expect(voice.said, hasLength(2));
        rig.controller.pause();
      });

      testWidgets('a seek while paused says nothing', (tester) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller.seek(_s(25));
        expect(voice.said, isEmpty);
        expect(voice.stops, 0);
      });

      testWidgets('a new speed is heard from the next sentence', (
        tester,
      ) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller
          ..play()
          ..setSpeed(PlaybackSpeed.x075);
        expect(voice.said, [('One.', 1.0)]);
        await voice.finish(tester);
        expect(voice.said.last, ('Two.', 0.75));
        rig.controller.pause();
      });

      testWidgets('a failing voice is reported and the timer plays on', (
        tester,
      ) async {
        final voice = _Voice()..failWith = StateError('no voice');
        final rig = await _loaded(tester, voice: voice);
        rig.controller.play();
        await tester.pump();
        expect(tester.takeException(), isA<StateError>());

        await tester.pump(const Duration(seconds: 15));
        expect(rig.state.position, _s(15), reason: 'not held');
        expect(rig.state.currentIndex, 1);
        expect(voice.said, hasLength(1), reason: 'not asked again');
        rig.controller.pause();
      });

      testWidgets('leaving stops the voice', (tester) async {
        final voice = _Voice();
        final rig = await _loaded(tester, voice: voice);
        rig.controller.play();
        await rig.leave(tester);
        expect(voice.stops, 1);
        await rig.expectQuiet(tester);
      });

      testWidgets('a silent engine leaves the timer alone', (tester) async {
        final rig = await _loaded(tester, voice: const SilentSpeechEngine());
        rig.controller.play();
        await tester.pump(const Duration(seconds: 15));
        expect(rig.state.position, _s(15));
        rig.controller.pause();
      });
    });

    group('the remembered speed (D-22)', () {
      test('starts at 1x, and at the speed picked last time', () {
        expect(_Rig().state.speed, PlaybackSpeed.x1);
        final prefs = MemoryDevicePrefs({PrefKeys.listenSpeed: 'x125'});
        expect(_Rig(prefs: prefs).state.speed, PlaybackSpeed.x125);
      });

      test('an unknown saved speed starts at 1x', () {
        final prefs = MemoryDevicePrefs({PrefKeys.listenSpeed: 'x3'});
        expect(_Rig(prefs: prefs).state.speed, PlaybackSpeed.x1);
      });

      test('a new speed is saved for the next Listen', () {
        final prefs = MemoryDevicePrefs();
        _Rig(prefs: prefs).controller.setSpeed(PlaybackSpeed.x075);
        expect(prefs.getString(PrefKeys.listenSpeed), 'x075');
        expect(_Rig(prefs: prefs).state.speed, PlaybackSpeed.x075);
      });
    });

    testWidgets('loads the transcript, then waits at the start', (
      tester,
    ) async {
      final rig = _Rig();
      expect(rig.state.transcript.isLoading, isTrue);
      expect(rig.state.currentIndex, isNull);
      await tester.pump();
      final state = rig.state;
      expect(state.transcript.value, same(_transcript));
      expect(state.position, Duration.zero);
      expect(state.playing, isFalse);
      expect(state.speed, PlaybackSpeed.x1);
      expect(state.total, _s(40));
      expect(state.currentIndex, 0);
      expect(state.fraction, 0);
      await rig.expectQuiet(tester);
    });

    testWidgets('playing moves the position on by a tick at a time', (
      tester,
    ) async {
      final rig = await _loaded(tester);
      rig.controller.play();
      expect(rig.state.playing, isTrue);
      await tester.pump(ListenController.tick);
      expect(rig.state.position, ListenController.tick);
      await tester.pump(const Duration(seconds: 1));
      expect(rig.state.position, _s(1.25));
      expect(rig.state.fraction, closeTo(1.25 / 40, 1e-9));
      rig.controller.pause();
    });

    testWidgets('the speed scales each tick', (tester) async {
      final rig = await _loaded(tester);
      for (final (speed, expected) in [
        (PlaybackSpeed.x075, 0.75),
        (PlaybackSpeed.x1, 1.0),
        (PlaybackSpeed.x125, 1.25),
        (PlaybackSpeed.x15, 1.5),
      ]) {
        rig.controller
          ..seek(Duration.zero)
          ..setSpeed(speed)
          ..play();
        await tester.pump(const Duration(seconds: 4));
        expect(rig.state.position, _s(4 * expected), reason: speed.label);
        rig.controller.pause();
      }
    });

    testWidgets('a new speed takes effect at once and moves nothing', (
      tester,
    ) async {
      final rig = await _loaded(tester);
      rig.controller.play();
      await tester.pump(const Duration(seconds: 2));
      expect(rig.state.position, _s(2));
      rig.controller.setSpeed(PlaybackSpeed.x15);
      expect(rig.state.position, _s(2), reason: 'the position stays');
      expect(rig.state.playing, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(rig.state.position, _s(5));
      rig.controller.pause();
    });

    testWidgets('pausing stops the position and the timer', (tester) async {
      final rig = await _loaded(tester);
      rig.controller.play();
      await tester.pump(const Duration(seconds: 3));
      rig.controller.pause();
      expect(rig.state.playing, isFalse);
      await rig.expectQuiet(tester);
      expect(rig.state.position, _s(3));
    });

    testWidgets('toggling plays and pauses', (tester) async {
      final rig = await _loaded(tester);
      rig.controller.togglePlaying();
      expect(rig.state.playing, isTrue);
      rig.controller.togglePlaying();
      expect(rig.state.playing, isFalse);
      await rig.expectQuiet(tester);
    });

    testWidgets('at the end it pauses, with the position at the end', (
      tester,
    ) async {
      final rig = await _loaded(tester);
      rig.controller
        ..seek(_s(38.5))
        ..play();
      await tester.pump(const Duration(seconds: 1));
      expect(rig.state.position, _s(39.5));
      expect(rig.state.playing, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(rig.state.position, rig.state.total);
      expect(rig.state.playing, isFalse);
      expect(rig.state.atEnd, isTrue);
      expect(rig.state.currentIndex, 3, reason: 'still the last sentence');
      await rig.expectQuiet(tester);
      expect(rig.state.position, _s(40));
    });

    testWidgets('a step past the end is held at the end', (tester) async {
      final rig = await _loaded(tester);
      rig.controller
        ..setSpeed(PlaybackSpeed.x15)
        ..seek(_s(39.8))
        ..play();
      await tester.pump(ListenController.tick);
      expect(rig.state.position, _s(40));
      expect(rig.state.playing, isFalse);
      await rig.expectQuiet(tester);
    });

    testWidgets('playing from the end starts again from zero', (tester) async {
      final rig = await _loaded(tester);
      rig.controller
        ..seek(_s(40))
        ..play();
      expect(rig.state.position, Duration.zero);
      expect(rig.state.playing, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(rig.state.position, _s(2));
      rig.controller.pause();
    });

    testWidgets('play does nothing before there is a transcript', (
      tester,
    ) async {
      final pending = Completer<Transcript>();
      final rig = _Rig(onTranscript: (_) => pending.future)..controller.play();
      expect(rig.state.playing, isFalse);
      pending.complete(const Transcript(materialId: 'm', total: Duration.zero));
      await tester.pump();
      rig.controller.play();
      expect(rig.state.playing, isFalse, reason: 'no sentences, no sound');
      await rig.expectQuiet(tester);
    });

    group('seek', () {
      testWidgets('moves to the position, held between 0 and the end', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller.seek(_s(12));
        expect(rig.state.position, _s(12));
        expect(rig.state.currentIndex, 1);
        rig.controller.seek(_s(-3));
        expect(rig.state.position, Duration.zero);
        rig.controller.seek(_s(100));
        expect(rig.state.position, _s(40));
        expect(rig.state.currentIndex, 3);
      });

      testWidgets('playing goes on from the new position', (tester) async {
        final rig = await _loaded(tester);
        rig.controller.play();
        await tester.pump(const Duration(seconds: 1));
        rig.controller.seek(_s(20));
        expect(rig.state.playing, isTrue);
        await tester.pump(const Duration(seconds: 1));
        expect(rig.state.position, _s(21));
        rig.controller.pause();
      });

      testWidgets('to the end while playing pauses', (tester) async {
        final rig = await _loaded(tester);
        rig.controller
          ..play()
          ..seek(_s(60));
        expect(rig.state.position, _s(40));
        expect(rig.state.playing, isFalse);
        await rig.expectQuiet(tester);
      });

      testWidgets('before the transcript is there it stays at zero', (
        tester,
      ) async {
        final rig = _Rig(onTranscript: (_) => Completer<Transcript>().future)
          ..controller.seek(_s(5));
        expect(rig.state.position, Duration.zero);
      });
    });

    group('skip back', () {
      testWidgets('from further than 2 s into a sentence, to its start', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(12.5))
          ..skipBack();
        expect(rig.state.position, _s(10));
      });

      testWidgets('from nearer its start, to the sentence before', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(11))
          ..skipBack();
        expect(rig.state.position, Duration.zero);
        rig.controller
          ..seek(_s(10))
          ..skipBack();
        expect(rig.state.position, Duration.zero, reason: 'at the start');
      });

      testWidgets('exactly 2 s in is still near the start', (tester) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(22))
          ..skipBack();
        expect(rig.state.position, _s(10));
      });

      testWidgets('in the first sentence it goes back to the beginning', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(5))
          ..skipBack();
        expect(rig.state.position, Duration.zero);
        rig.controller
          ..seek(_s(1))
          ..skipBack();
        expect(rig.state.position, Duration.zero);
      });

      testWidgets('from the end, to the start of the last sentence', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(40))
          ..skipBack();
        expect(rig.state.position, _s(30));
      });

      testWidgets('while playing, playing goes on', (tester) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(25))
          ..play()
          ..skipBack();
        expect(rig.state.position, _s(20));
        expect(rig.state.playing, isTrue);
        rig.controller.pause();
      });
    });

    group('skip forward', () {
      testWidgets('to the start of the next sentence', (tester) async {
        final rig = await _loaded(tester);
        rig.controller.skipForward();
        expect(rig.state.position, _s(10));
        rig.controller
          ..seek(_s(17))
          ..skipForward();
        expect(rig.state.position, _s(20));
      });

      testWidgets('from the last sentence, to the end, paused', (tester) async {
        final rig = await _loaded(tester);
        rig.controller
          ..seek(_s(33))
          ..play()
          ..skipForward();
        expect(rig.state.position, _s(40));
        expect(rig.state.playing, isFalse);
        await rig.expectQuiet(tester);
        rig.controller.skipForward();
        expect(rig.state.position, _s(40), reason: 'nothing after it');
      });

      testWidgets('without sentences it does nothing', (tester) async {
        final rig = _Rig(
          onTranscript: (_) => Future.value(
            const Transcript(materialId: 'm', total: Duration(seconds: 5)),
          ),
        );
        await tester.pump();
        rig.controller
          ..skipForward()
          ..skipBack();
        expect(rig.state.position, Duration.zero);
      });
    });

    group('the current sentence', () {
      test('is the last one that has started', () {
        ListenState at(Duration position) => ListenState(
          transcript: const AsyncData(_transcript),
          position: position,
        );
        expect(at(Duration.zero).currentIndex, 0);
        expect(at(_s(9.999)).currentIndex, 0);
        expect(at(_s(10)).currentIndex, 1);
        expect(at(_s(29.9)).currentIndex, 2);
        expect(at(_s(40)).currentIndex, 3);
      });

      test('stays on the one before while a gap goes by', () {
        const gapped = Transcript(
          materialId: 'm',
          total: Duration(seconds: 30),
          sentences: [
            TranscriptSentence(
              text: 'A.',
              start: Duration(seconds: 2),
              end: Duration(seconds: 5),
            ),
            TranscriptSentence(
              text: 'B.',
              start: Duration(seconds: 10),
              end: Duration(seconds: 20),
            ),
          ],
        );
        ListenState at(Duration position) => ListenState(
          transcript: const AsyncData(gapped),
          position: position,
        );
        expect(at(Duration.zero).currentIndex, 0, reason: 'before the first');
        expect(at(_s(7)).currentIndex, 0, reason: 'in the gap');
        expect(at(_s(10)).currentIndex, 1);
      });
    });

    group('loading', () {
      testWidgets('a failure is kept, and reload tries again', (tester) async {
        var calls = 0;
        final rig = _Rig(
          onTranscript: (_) async {
            calls++;
            if (calls == 1) throw const RepositoryException('no transcript');
            return _transcript;
          },
        );
        await tester.pump();
        expect(rig.state.transcript.hasError, isTrue);
        expect(rig.state.transcript.isLoading, isFalse);

        rig.controller
          ..setSpeed(PlaybackSpeed.x15)
          ..reload();
        expect(rig.state.transcript.isLoading, isTrue);
        await tester.pump();
        expect(rig.state.transcript.value, same(_transcript));
        expect(rig.state.speed, PlaybackSpeed.x15, reason: 'kept');
        expect(calls, 2);
        rig.controller
          ..play()
          ..pause();
        await rig.expectQuiet(tester);
      });

      testWidgets('an answer to an older load is ignored', (tester) async {
        final first = Completer<Transcript>();
        var calls = 0;
        final rig = _Rig(
          onTranscript: (_) {
            calls++;
            return calls == 1 ? first.future : Future.value(_transcript);
          },
        );
        rig.controller.reload();
        await tester.pump();
        expect(rig.state.transcript.value, same(_transcript));
        first.complete(
          const Transcript(materialId: 'm', total: Duration(seconds: 1)),
        );
        await tester.pump();
        expect(rig.state.transcript.value, same(_transcript));
      });

      testWidgets('an answer after the screen was left does not throw', (
        tester,
      ) async {
        final pending = Completer<Transcript>();
        final rig = _Rig(onTranscript: (_) => pending.future);
        await rig.leave(tester);
        expect(rig.c.read(_listen.exists), isFalse, reason: 'auto-disposed');
        pending.complete(_transcript);
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('a failure after the screen was left does not throw', (
        tester,
      ) async {
        final pending = Completer<Transcript>();
        final rig = _Rig(onTranscript: (_) => pending.future);
        await rig.leave(tester);
        pending.completeError(const RepositoryException('late'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    });

    group('leaving', () {
      testWidgets('while playing stops the timer', (tester) async {
        final rig = await _loaded(tester);
        rig.controller.play();
        await tester.pump(const Duration(seconds: 1));
        expect(rig.changes, greaterThan(0));
        await rig.leave(tester);
        expect(rig.c.read(_listen.exists), isFalse);
        final before = rig.changes;
        await tester.pump(const Duration(seconds: 5));
        expect(rig.changes, before);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a disposed container leaves no timer', (tester) async {
        final rig = await _loaded(tester);
        rig.controller.play();
        rig.c.dispose();
        await tester.pump(const Duration(seconds: 5));
        expect(tester.takeException(), isNull);
      });

      testWidgets('coming back starts from the beginning, at the last speed', (
        tester,
      ) async {
        final rig = await _loaded(tester);
        rig.controller
          ..setSpeed(PlaybackSpeed.x15)
          ..seek(_s(20));
        await rig.leave(tester);
        rig.c.listen(_listen, (_, _) {});
        await tester.pump();
        expect(rig.state.position, Duration.zero);
        expect(rig.state.speed, PlaybackSpeed.x15, reason: 'remembered, D-22');
      });
    });
  });
}
