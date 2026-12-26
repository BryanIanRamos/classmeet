import '../../core/assets/app_sounds.dart';

/// Plays the games' sound effects.
///
/// On the phone this is `DeviceSoundPlayer`, chosen in `main`. Everywhere
/// else (tests, renders, desktop builds) the app uses [SilentSoundPlayer].
/// Sounds are extras: neither call throws, and a sound that cannot play is
/// skipped.
abstract interface class SoundPlayer {
  /// Gets [sounds] ready, so that each starts at once when played.
  Future<void> load(Iterable<AppSound> sounds);

  /// Starts [sound] from its beginning, over any others playing.
  Future<void> play(AppSound sound);
}

/// Plays nothing.
final class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  Future<void> load(Iterable<AppSound> sounds) async {}

  @override
  Future<void> play(AppSound sound) async {}
}
