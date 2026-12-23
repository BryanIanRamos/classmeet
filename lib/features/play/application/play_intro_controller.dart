import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/device_prefs.dart';
import '../../../data/providers.dart';
import 'game_guides.dart';

/// What this device has shown in full (D-47): the games' guides and the
/// power-up cards, by [GameGuide.name] and `PowerCard.id`.
final class PlayIntroSeen {
  const PlayIntroSeen({this.guides = const {}, this.cards = const {}});

  final Set<String> guides;
  final Set<String> cards;

  bool sawGuide(GameGuide guide) => guides.contains(guide.name);
  bool sawCard(String id) => cards.contains(id);
}

/// Reads and saves [PlayIntroSeen]: a guide opens by itself until it was
/// seen once, and a power-up card pops up in full the first time only.
class PlayIntroController extends Notifier<PlayIntroSeen> {
  DevicePrefs get _prefs => ref.read(devicePrefsProvider);

  static Set<String> _read(DevicePrefs prefs, String key) => {
    for (final name in (prefs.getString(key) ?? '').split(','))
      if (name.isNotEmpty) name,
  };

  @override
  PlayIntroSeen build() {
    final prefs = ref.watch(devicePrefsProvider);
    return PlayIntroSeen(
      guides: _read(prefs, PrefKeys.playSeenGuides),
      cards: _read(prefs, PrefKeys.playSeenCards),
    );
  }

  Future<void> sawGuide(GameGuide guide) async {
    if (state.sawGuide(guide)) return;
    final guides = {...state.guides, guide.name};
    state = PlayIntroSeen(guides: guides, cards: state.cards);
    await writeOrReport(
      () => _prefs.setString(PrefKeys.playSeenGuides, guides.join(',')),
      what: 'the guides seen',
    );
  }

  Future<void> sawCard(String id) async {
    if (state.sawCard(id)) return;
    final cards = {...state.cards, id};
    state = PlayIntroSeen(guides: state.guides, cards: cards);
    await writeOrReport(
      () => _prefs.setString(PrefKeys.playSeenCards, cards.join(',')),
      what: 'the cards seen',
    );
  }
}

/// Whether the games show their guides and power-up cards (D-47). The
/// games' own tests turn them off, so nothing pops up over what they test.
final playIntrosProvider = Provider<bool>((_) => true);

final playIntroProvider = NotifierProvider<PlayIntroController, PlayIntroSeen>(
  PlayIntroController.new,
);
