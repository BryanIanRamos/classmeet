import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/assets/app_sounds.dart';
import '../../../data/device/sound_player.dart';
import '../../../data/local/device_prefs.dart';
import '../../../data/providers.dart';

/// Whether the games play sound effects: on until the student turns them off
/// in Settings → Accessibility, kept on this device.
class GameSoundsOnController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(devicePrefsProvider).getBool(PrefKeys.playSounds) ?? true;

  Future<void> set({required bool on}) {
    state = on;
    return writeOrReport(
      () => ref.read(devicePrefsProvider).setBool(PrefKeys.playSounds, on),
      what: 'the sound effects setting',
    );
  }
}

final gameSoundsOnProvider = NotifierProvider<GameSoundsOnController, bool>(
  GameSoundsOnController.new,
);

/// A sound and when it plays, counted from what caused it.
typedef GameSoundCue = ({AppSound sound, Duration at});

GameSoundCue cueNow(AppSound sound) => (sound: sound, at: Duration.zero);

/// A timer ticks aloud from here down, in every game.
const tickFrom = 5;

/// The tick of a clock that went from [before] to [after] seconds.
List<GameSoundCue> tickCue(int? before, int? after) =>
    after != null &&
        before != null &&
        after < before &&
        after > 0 &&
        after <= tickFrom
    ? [cueNow(AppSound.tick)]
    : const [];

/// Plays a game's sounds while its screen is open; closing the screen drops
/// the ones still to come. Silent when the setting is off.
class GameSounds {
  GameSounds(this._player, {required this.isOn});

  final SoundPlayer _player;
  final bool Function() isOn;
  final _waiting = <Timer>{};

  void load(Iterable<AppSound> sounds) {
    if (isOn()) unawaited(_player.load(sounds));
  }

  void play(AppSound sound) {
    if (isOn()) unawaited(_player.play(sound));
  }

  void playAll(Iterable<GameSoundCue> cues) {
    // Nothing to hear: no timers either.
    if (_player is SilentSoundPlayer || !isOn()) return;
    for (final (:sound, :at) in cues) {
      if (at == Duration.zero) {
        play(sound);
        continue;
      }
      late final Timer timer;
      timer = Timer(at, () {
        _waiting.remove(timer);
        play(sound);
      });
      _waiting.add(timer);
    }
  }

  void dispose() {
    for (final timer in _waiting) {
      timer.cancel();
    }
    _waiting.clear();
  }
}

/// The sounds of the game on screen, which watches it.
final gameSoundsProvider = Provider.autoDispose<GameSounds>((ref) {
  final sounds = GameSounds(
    ref.watch(soundPlayerProvider),
    isOn: () => ref.read(gameSoundsOnProvider),
  );
  ref.onDispose(sounds.dispose);
  return sounds;
});
