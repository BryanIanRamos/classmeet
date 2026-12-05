import 'package:classmeet/data/device/speech_engine.dart';
import 'package:classmeet/data/device/tts_speech_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// What the engine asks the plugin for, as (method, argument).
  late List<(String, Object?)> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          calls.add((call.method, call.arguments));
          return 1;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
  });

  test('the pace factor maps to half of flutter_tts\'s 0–1 rate', () {
    expect(TtsSpeechEngine.platformRate(0.75), 0.375);
    expect(TtsSpeechEngine.platformRate(1), 0.5);
    expect(TtsSpeechEngine.platformRate(1.25), 0.625);
    expect(TtsSpeechEngine.platformRate(1.5), 0.75);
    expect(TtsSpeechEngine.platformRate(3), 1.0, reason: 'held to the range');
  });

  test('speaks with completion awaited, set up once, at each rate', () async {
    final engine = TtsSpeechEngine();
    expect(engine.speaks, isTrue);
    await engine.speak('One.', rate: 1);
    await engine.speak('Two.', rate: 1.5);
    expect(calls, [
      ('awaitSpeakCompletion', true),
      ('setSpeechRate', 0.5),
      ('speak', 'One.'),
      ('setSpeechRate', 0.75),
      ('speak', 'Two.'),
    ]);
  });

  test('stop reaches the plugin', () async {
    await TtsSpeechEngine().stop();
    expect(calls, [('stop', null)]);
  });

  test('the silent engine makes no sound and answers at once', () async {
    const engine = SilentSpeechEngine();
    expect(engine.speaks, isFalse);
    await engine.speak('One.', rate: 1);
    await engine.stop();
    expect(calls, isEmpty);
  });
}
