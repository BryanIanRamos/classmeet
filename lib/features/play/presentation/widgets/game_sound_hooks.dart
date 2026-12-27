import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_sounds.dart';
import '../../../../core/theme/app_motion.dart';
import '../../application/game_sounds.dart';
import '../../application/power_cards.dart';
import 'play_intro_layer.dart';

/// What a game's screen does for its sounds: [loadSounds] in `initState`,
/// [keepSounds] in `build`, then [playCues] on each change of its state.
mixin GameSoundHooks<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  PowerCard? _heardCard;

  void loadSounds(Iterable<AppSound> sounds) =>
      ref.read(gameSoundsProvider).load(sounds);

  /// Keeps the sounds, and those still to come, while the screen is open.
  void keepSounds() => ref.watch(gameSoundsProvider);

  void playCues(Iterable<GameSoundCue> cues) =>
      ref.read(gameSoundsProvider).playAll(cues);

  /// The game's animations run (no reduced motion): cues wait for them.
  bool get soundsAnimate =>
      AppMotion.of(context, AppMotion.standard) > Duration.zero;

  /// Each new card that pops up in full on [host] is heard.
  void hearCard(PlayIntroHost host) {
    final card = host.popup;
    if (card != null && !identical(card, _heardCard)) {
      ref.read(gameSoundsProvider).play(AppSound.cardPop);
    }
    _heardCard = card;
  }
}
