import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../application/power_cards.dart';
import 'power_card.dart';

/// A power-up card in full, over the game (D-47): the screen dims, the card
/// rises face down, flips over, and waits for "Got it" (and an optional
/// [actionLabel], such as "Cast now"). The game's clock waits meanwhile;
/// the screen that shows it pauses its own clock.
///
/// With [closeAfter] it closes by itself after that time (the deal
/// included), a bar under the buttons running down meanwhile; with
/// [tapToClose] a tap anywhere closes it.
///
/// With reduced motion the card is just there, face up.
class PowerCardPopup extends StatefulWidget {
  const PowerCardPopup({
    super.key,
    required this.card,
    required this.onDone,
    this.actionLabel,
    this.onAction,
    this.closeAfter,
    this.tapToClose = false,
  });

  final PowerCard card;
  final VoidCallback onDone;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// It closes by itself after this, the deal included; null = it waits.
  final Duration? closeAfter;

  /// A tap anywhere closes it.
  final bool tapToClose;

  static const newHeading = 'New power-up!';
  static const theirsHeading = 'Watch out!';
  static const doneLabel = 'Got it';
  static const tapHint = 'Tap anywhere to close';

  static const doneKey = ValueKey('power-card-popup-done');
  static const actionKey = ValueKey('power-card-popup-action');
  static const timerKey = ValueKey('power-card-popup-timer');

  /// The bar that runs down before it closes by itself.
  static const timerHeight = 4.0;
  static const timerTrackAlpha = 0.3;

  /// The least time the bar runs, after the deal.
  static const minCountdown = Duration(seconds: 1);

  /// The card's width; it shrinks to fit a narrow screen.
  static const cardWidth = 260.0;

  static const duration = Duration(milliseconds: 900);

  /// How far below its place the card starts, as a share of its height.
  static const rise = 0.6;

  /// Its tilt as it starts to rise, in turns.
  static const tilt = -0.03;

  static String headingOf(PowerCard card) =>
      card.theirs ? theirsHeading : newHeading;

  @override
  State<PowerCardPopup> createState() => _PowerCardPopupState();
}

class _PowerCardPopupState extends State<PowerCardPopup>
    with TickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: PowerCardPopup.duration,
  );

  /// The rise: from below, tilted and small, to its place.
  late final Animation<double> _rise = CurvedAnimation(
    parent: _motion,
    curve: const Interval(0, 0.55, curve: Curves.easeOutBack),
  );

  /// The flip: face down (0) to face up (1).
  late final Animation<double> _flip = CurvedAnimation(
    parent: _motion,
    curve: const Interval(0.45, 1, curve: Curves.easeInOutCubic),
  );

  /// Runs down after the deal; at its end the card closes by itself.
  AnimationController? _countdown;
  var _done = false;

  @override
  void initState() {
    super.initState();
    final closeAfter = widget.closeAfter;
    if (closeAfter != null) {
      final left = closeAfter - PowerCardPopup.duration;
      _countdown =
          AnimationController(
            vsync: this,
            duration: left < PowerCardPopup.minCountdown
                ? PowerCardPopup.minCountdown
                : left,
          )..addStatusListener((status) {
            if (status == AnimationStatus.completed) _close();
          });
      _motion.addStatusListener((status) {
        if (status == AnimationStatus.completed) _startCountdown();
      });
    }
  }

  void _startCountdown() {
    final countdown = _countdown;
    if (countdown == null || countdown.isAnimating || countdown.value > 0) {
      return;
    }
    countdown.forward();
  }

  /// Closes once, whether the bar ran out or the screen was tapped.
  void _close() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
      _startCountdown();
    } else if (!_motion.isAnimating && _motion.value == 0) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _countdown?.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final action = widget.actionLabel;
    final countdown = _countdown;
    return Material(
      color: AppColors.black50,
      child: GestureDetector(
        // Buttons take their own taps; the rest of the screen closes it.
        onTap: widget.tapToClose ? _close : null,
        behavior: HitTestBehavior.opaque,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _rise,
                    child: Text(
                      PowerCardPopup.headingOf(card),
                      textAlign: TextAlign.center,
                      style: AppTypography.h5.copyWith(color: AppColors.onFill),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: PowerCardPopup.cardWidth,
                    ),
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (context, child) => _dealt(child!),
                      child: PowerCardView(card: card),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: PowerCardPopup.cardWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (action != null) ...[
                          AppButton(
                            key: PowerCardPopup.actionKey,
                            label: action,
                            onPressed: widget.onAction,
                            expand: true,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        AppButton(
                          key: PowerCardPopup.doneKey,
                          label: PowerCardPopup.doneLabel,
                          onPressed: _close,
                          // A second filled button: an outline one is lost
                          // on the dimmed game.
                          tone: action == null
                              ? AppButtonTone.sage
                              : AppButtonTone.neutral,
                          expand: true,
                        ),
                        if (countdown != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                PowerCardPopup.timerHeight / 2,
                              ),
                              child: AnimatedBuilder(
                                animation: countdown,
                                builder: (context, _) =>
                                    LinearProgressIndicator(
                                      key: PowerCardPopup.timerKey,
                                      value: 1 - countdown.value,
                                      minHeight: PowerCardPopup.timerHeight,
                                      color: AppColors.onFill,
                                      backgroundColor: AppColors.onFill
                                          .withValues(
                                            alpha:
                                                PowerCardPopup.timerTrackAlpha,
                                          ),
                                    ),
                              ),
                            ),
                          ),
                        ],
                        if (widget.tapToClose) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            PowerCardPopup.tapHint,
                            textAlign: TextAlign.center,
                            style: AppTypography.c1.copyWith(
                              color: AppColors.onFill,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// [face] where the motion has it: rising, then turning over.
  Widget _dealt(Widget face) {
    final rise = _rise.value;
    final flip = _flip.value;
    final angle = (1 - flip) * pi;
    final faceUp = angle <= pi / 2;
    return FractionalTranslation(
      translation: Offset(0, (1 - rise) * PowerCardPopup.rise),
      child: Transform.rotate(
        angle: (1 - rise) * PowerCardPopup.tilt * 2 * pi,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: faceUp
              ? face
              : Stack(
                  children: [
                    // Keeps the card's size while its back shows.
                    Opacity(opacity: 0, child: face),
                    Positioned.fill(child: _Back(card: widget.card)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The back of a card: its tone's ink with a sparkle in the middle.
class _Back extends StatelessWidget {
  const _Back({required this.card});

  final PowerCard card;

  static const glyphSize = 64.0;

  @override
  Widget build(BuildContext context) {
    final tone = card.tone;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone == PowerCardTone.night ? AppColors.grey900 : tone.ink,
        borderRadius: BorderRadius.circular(PowerCardSize.large.radius),
        border: Border.all(
          color: AppColors.onFill,
          width: PowerCardSize.large.border,
        ),
      ),
      child: const Center(
        child: Icon(
          AppIcons.sparkles,
          size: glyphSize,
          color: AppColors.onFill,
        ),
      ),
    );
  }
}
