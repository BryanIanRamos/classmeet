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
/// With reduced motion the card is just there, face up.
class PowerCardPopup extends StatefulWidget {
  const PowerCardPopup({
    super.key,
    required this.card,
    required this.onDone,
    this.actionLabel,
    this.onAction,
  });

  final PowerCard card;
  final VoidCallback onDone;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const newHeading = 'New power-up!';
  static const theirsHeading = 'Watch out!';
  static const doneLabel = 'Got it';

  static const doneKey = ValueKey('power-card-popup-done');
  static const actionKey = ValueKey('power-card-popup-action');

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
    with SingleTickerProviderStateMixin {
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
    } else if (!_motion.isAnimating && _motion.value == 0) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final action = widget.actionLabel;
    return Material(
      color: AppColors.black50,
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
                    style: AppTypography.h5.copyWith(color: AppColors.white),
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
                        onPressed: widget.onDone,
                        // A second filled button: an outline one is lost
                        // on the dimmed game.
                        tone: action == null
                            ? AppButtonTone.sage
                            : AppButtonTone.neutral,
                        expand: true,
                      ),
                    ],
                  ),
                ),
              ],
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
          color: AppColors.white,
          width: PowerCardSize.large.border,
        ),
      ),
      child: const Center(
        child: Icon(AppIcons.sparkles, size: glyphSize, color: AppColors.white),
      ),
    );
  }
}
