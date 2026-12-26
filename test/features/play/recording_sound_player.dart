import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/data/device/sound_player.dart';

/// Notes what a game loads and plays.
final class RecordingSoundPlayer implements SoundPlayer {
  final loaded = <AppSound>[];
  final played = <AppSound>[];

  /// What played since the last call.
  List<AppSound> take() {
    final now = [...played];
    played.clear();
    return now;
  }

  @override
  Future<void> load(Iterable<AppSound> sounds) async => loaded.addAll(sounds);

  @override
  Future<void> play(AppSound sound) async => played.add(sound);
}
