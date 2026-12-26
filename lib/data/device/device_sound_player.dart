import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../core/assets/app_sounds.dart';
import 'sound_player.dart';

/// [SoundPlayer] on the phone's speaker (audioplayers).
///
/// Only `main` creates it, on Android and iOS. Each sound keeps one player
/// in low-latency mode (Android's SoundPool), so it starts with the blow it
/// belongs to; playing it again starts it over. The sounds mix with the
/// music of other apps instead of stopping it ([context]).
final class DeviceSoundPlayer implements SoundPlayer {
  DeviceSoundPlayer();

  final _players = <AppSound, Future<AudioPlayer?>>{};

  /// Android: game sounds at the media volume, without taking audio focus.
  /// iOS: ambient, which mixes and follows the silent switch.
  static final context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> load(Iterable<AppSound> sounds) async {
    for (final sound in sounds) {
      await _playerOf(sound);
    }
  }

  @override
  Future<void> play(AppSound sound) async {
    final player = await _playerOf(sound);
    if (player == null) return;
    try {
      await player.stop();
      await player.resume();
    } on Object catch (error, stack) {
      _report(error, stack, sound);
    }
  }

  Future<AudioPlayer?> _playerOf(AppSound sound) =>
      _players[sound] ??= _create(sound);

  Future<AudioPlayer?> _create(AppSound sound) async {
    try {
      // The app's asset paths are whole, so the player adds no prefix.
      final player = AudioPlayer()..audioCache = AudioCache(prefix: '');
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setAudioContext(context);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(sound.path));
      return player;
    } on Object catch (error, stack) {
      _report(error, stack, sound);
      return null;
    }
  }

  static void _report(Object error, StackTrace stack, AppSound sound) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'classmeet',
        context: ErrorDescription('while playing the sound ${sound.name}'),
      ),
    );
  }
}
