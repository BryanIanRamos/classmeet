import 'package:classmeet/core/assets/app_sounds.dart';
import 'package:classmeet/data/device/sound_player.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/game_sounds.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recording_sound_player.dart';

/// The games' sound service and its setting.

const _cues = <GameSoundCue>[
  (sound: AppSound.correct, at: Duration.zero),
  (sound: AppSound.hit, at: Duration(milliseconds: 280)),
];

ProviderContainer _container(SoundPlayer player, MemoryDevicePrefs prefs) {
  final container = ProviderContainer(
    overrides: [
      soundPlayerProvider.overrideWithValue(player),
      devicePrefsProvider.overrideWithValue(prefs),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  testWidgets('cues play at their time', (tester) async {
    final player = RecordingSoundPlayer();
    final container = _container(player, MemoryDevicePrefs());
    final sub = container.listen(gameSoundsProvider, (_, _) {});
    sub.read().playAll(_cues);
    expect(player.played, [AppSound.correct]);
    await tester.pump(const Duration(milliseconds: 279));
    expect(player.played, [AppSound.correct]);
    await tester.pump(const Duration(milliseconds: 1));
    expect(player.played, [AppSound.correct, AppSound.hit]);
  });

  testWidgets('leaving the game drops the sounds to come', (tester) async {
    final player = RecordingSoundPlayer();
    final container = _container(player, MemoryDevicePrefs());
    final sub = container.listen(gameSoundsProvider, (_, _) {});
    sub.read().playAll(_cues);
    sub.close();
    await tester.pump(const Duration(seconds: 1));
    expect(player.played, [AppSound.correct]);
  });

  testWidgets('off: nothing loads or plays; the choice is kept', (
    tester,
  ) async {
    final player = RecordingSoundPlayer();
    final prefs = MemoryDevicePrefs();
    final container = _container(player, prefs);
    expect(container.read(gameSoundsOnProvider), isTrue, reason: 'default');
    await container.read(gameSoundsOnProvider.notifier).set(on: false);
    expect(prefs.getBool(PrefKeys.playSounds), isFalse);

    final sub = container.listen(gameSoundsProvider, (_, _) {});
    sub.read()
      ..load(AppSound.values)
      ..play(AppSound.tap)
      ..playAll(_cues);
    await tester.pump(const Duration(seconds: 1));
    expect(player.loaded, isEmpty);
    expect(player.played, isEmpty);
  });

  testWidgets('turned off between a cue and its time: not heard', (
    tester,
  ) async {
    final player = RecordingSoundPlayer();
    final container = _container(player, MemoryDevicePrefs());
    final sub = container.listen(gameSoundsProvider, (_, _) {});
    sub.read().playAll(_cues);
    await container.read(gameSoundsOnProvider.notifier).set(on: false);
    await tester.pump(const Duration(seconds: 1));
    expect(player.played, [AppSound.correct]);
  });
}
