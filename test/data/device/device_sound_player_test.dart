import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/data/device/device_sound_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every sound is a 44.1 kHz mono 16-bit WAV under 2 seconds', () {
    for (final sound in AppSound.values) {
      final bytes = File(sound.path).readAsBytesSync();
      final data = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(data.getUint16(22, Endian.little), 1, reason: sound.name);
      expect(data.getUint32(24, Endian.little), 44100, reason: sound.name);
      expect(data.getUint16(34, Endian.little), 16, reason: sound.name);
      expect(bytes.length, lessThan(44 + 2 * 44100 * 2), reason: sound.name);
    }
  });

  test('mixes with other apps instead of taking audio focus', () {
    final context = DeviceSoundPlayer.context;
    expect(context.android.audioFocus, AndroidAudioFocus.none);
    expect(context.iOS.category, AVAudioSessionCategory.ambient);
  });

  test('a phone that cannot play reports once and never throws', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channels = [
      MethodChannel('xyz.luan/audioplayers'),
      MethodChannel('xyz.luan/audioplayers.global'),
    ];
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'broken'),
      );
    }
    final reported = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() {
      FlutterError.onError = before;
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    final player = DeviceSoundPlayer();
    await player.play(AppSound.tap);
    await player.play(AppSound.tap);
    expect(reported, hasLength(1));
  });
}
