import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../application/game_guides.dart';
import '../../application/power_cards.dart';
import 'game_guide_view.dart';
import 'power_card.dart';
import 'power_card_popup.dart';

/// A power-up card waiting to pop up in full, with an optional action.
final class _Announced {
  const _Announced(
    this.card,
    this.actionLabel,
    this.onAction, {
    this.closeAfter,
  });

  final PowerCard card;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// It closes by itself after this; null = it waits for a tap.
  final Duration? closeAfter;
}

/// What a game shows over itself (D-47): its how-to-play guide, power-up
/// cards in full (one at a time, in order) and the short strip.
///
/// A card the device has not shown in full pops up in full and waits; one
/// it has shows as a strip for [stripTime] and the game goes on. While the
/// guide or a full card is up the game is [paused]: its screen stops its
/// clock. With [enabled] off (tests of the game itself) nothing pops up
/// and the guide opens only from [openGuide].
///
/// With [cardTime] a card that pops up by itself closes after that time
/// (one asked for, by a tap, still waits); with [tapToClose] a tap
/// anywhere on the dimmed screen closes a card in full.
class PlayIntroHost extends ChangeNotifier {
  PlayIntroHost({
    required this.guide,
    required this.enabled,
    required bool sawGuide,
    required this.isCardSeen,
    required this.onSawGuide,
    required this.onSawCard,
    this.cardTime,
    this.tapToClose = false,
  }) : _guideOpen = enabled && !sawGuide;

  final GameGuide guide;
  final bool enabled;

  /// The device has shown the card with this id in full.
  final bool Function(String id) isCardSeen;
  final VoidCallback onSawGuide;
  final ValueChanged<String> onSawCard;

  /// How long a card that pops up by itself stays; null = until a tap.
  final Duration? cardTime;

  /// A tap anywhere closes a card in full, not only "Got it".
  final bool tapToClose;

  static const stripTime = Duration(milliseconds: 2400);

  bool _guideOpen;
  final _queue = Queue<_Announced>();
  _Announced? _popup;
  PowerCard? _strip;
  Timer? _stripTimer;

  /// Ids shown in full while the device's flag is still being written.
  final _shown = <String>{};

  bool get guideOpen => _guideOpen;
  PowerCard? get popup => _popup?.card;
  PowerCard? get strip => _strip;

  /// The game's clock waits.
  bool get paused => _guideOpen || _popup != null;

  void openGuide() {
    if (_guideOpen) return;
    _guideOpen = true;
    notifyListeners();
  }

  void closeGuide() {
    if (!_guideOpen) return;
    _guideOpen = false;
    onSawGuide();
    notifyListeners();
  }

  /// [card] has just become a thing to know: in full the first time, as a
  /// strip after that (unless [stripIfSeen] is off: the game already shows
  /// it), or in full every time with [always]. [actionLabel] and
  /// [onAction] add a button to the full card (such as "Cast now").
  void announce(
    PowerCard card, {
    String? actionLabel,
    VoidCallback? onAction,
    bool stripIfSeen = true,
    bool always = false,
  }) {
    if (!enabled) return;
    final seen = isCardSeen(card.id) || _shown.contains(card.id);
    if (seen && !always) {
      if (stripIfSeen) _showStrip(card);
      return;
    }
    _shown.add(card.id);
    _queue.add(_Announced(card, actionLabel, onAction, closeAfter: cardTime));
    if (_popup == null) _next();
    notifyListeners();
  }

  /// [card] in full now, asked for (a tap on a card): even with [enabled]
  /// off, and seen or not.
  void show(PowerCard card) {
    _queue.addFirst(_Announced(card, null, null));
    if (_popup == null) _next();
    notifyListeners();
  }

  void _next() {
    _popup = _queue.isEmpty ? null : _queue.removeFirst();
    if (_popup != null) _deals++;
  }

  /// Cards dealt in full so far: each one is a new pop-up, even the same
  /// card again.
  var _deals = 0;

  void _showStrip(PowerCard card) {
    _strip = card;
    _stripTimer?.cancel();
    _stripTimer = Timer(stripTime, () {
      _strip = null;
      notifyListeners();
    });
    notifyListeners();
  }

  /// The strip is tapped: its card in full.
  void openStrip() {
    final card = _strip;
    if (card == null) return;
    _stripTimer?.cancel();
    _strip = null;
    _queue.addFirst(_Announced(card, null, null));
    if (_popup == null) _next();
    notifyListeners();
  }

  /// "Got it" on the card in full: the next one, or back to the game.
  void closePopup() {
    final shown = _popup;
    if (shown == null) return;
    onSawCard(shown.card.id);
    _next();
    notifyListeners();
  }

  void _act() {
    final action = _popup?.onAction;
    closePopup();
    action?.call();
  }

  /// Back closes the guide or the card in full first; true when it did.
  bool closeTop() {
    if (_guideOpen) {
      closeGuide();
      return true;
    }
    if (_popup != null) {
      closePopup();
      return true;
    }
    return false;
  }

  /// A new game from the start (Fight again): nothing waits to pop up.
  void clear() {
    _queue.clear();
    _popup = null;
    _strip = null;
    _stripTimer?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _stripTimer?.cancel();
    super.dispose();
  }
}

/// [child] (a game's page) under what [host] shows: the strip near the top,
/// then a card in full, then the guide over everything.
class PlayIntroLayer extends StatelessWidget {
  const PlayIntroLayer({
    super.key,
    required this.host,
    required this.child,
    this.stripTop = kMinInteractiveDimension + AppSpacing.xs,
  });

  final PlayIntroHost host;
  final Widget child;

  /// How far below the safe area the strip sits: under the top bar.
  final double stripTop;

  static const stripKey = ValueKey('play-intro-strip');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: host,
      builder: (context, _) {
        final strip = host.strip;
        final popup = host._popup;
        final still = MediaQuery.disableAnimationsOf(context);
        return Stack(
          children: [
            child,
            Positioned(
              top: MediaQuery.paddingOf(context).top + stripTop,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: AnimatedSwitcher(
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                transitionBuilder: (child, motion) => SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.6),
                    end: Offset.zero,
                  ).animate(motion),
                  child: FadeTransition(opacity: motion, child: child),
                ),
                child: strip == null
                    ? const SizedBox.shrink()
                    : PowerCardStrip(
                        key: ValueKey((stripKey, strip.id, strip.kicker)),
                        card: strip,
                        onTap: host.openStrip,
                      ),
              ),
            ),
            if (popup != null)
              Positioned.fill(
                child: PowerCardPopup(
                  // A new deal for each card.
                  key: ValueKey(('power-card-popup', host._deals)),
                  card: popup.card,
                  onDone: host.closePopup,
                  actionLabel: popup.actionLabel,
                  onAction: popup.onAction == null ? null : host._act,
                  closeAfter: popup.closeAfter,
                  tapToClose: host.tapToClose,
                ),
              ),
            if (host.guideOpen)
              Positioned.fill(
                child: GameGuideView(
                  guide: host.guide,
                  onDone: host.closeGuide,
                ),
              ),
          ],
        );
      },
    );
  }
}
