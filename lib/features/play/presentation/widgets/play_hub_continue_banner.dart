import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/illustrated_card.dart';
import '../../../../core/widgets/layout/screen_background.dart';
import '../../../../data/models/quiz.dart';

/// "Continue your quiz" on the Play hub (frame 122, "Frame 1184"): the
/// overline "READY FOR A CHALLENGE?", the title, the quiz's name and size, a
/// gamepad button and the wide "Play now" button, on a Plume-500 card.
///
/// 394×178 on the 428 frame, radius 16, Plume-300 border. The content sits 17
/// from every side (16 plus the border): a 72 tall row of three text lines
/// (B3, S1 and C1, 4 apart; the first and last at 60 % white, the title white)
/// with the 40 gamepad button centred at its end, 24 of space, and the 48
/// tall button. The gamepad button is Sage-50 with a Plume-500 icon and
/// radius 8. "Play now" is Plume-50 with a Plume-500 label, which no
/// `AppButton` tone draws (they fill with the dark tone): its sizes and
/// states come from `AppButton`, its colours from here.
///
/// Both buttons do the same, [onPlay]; the gamepad one is a second way in
/// and is left out of the screen reader's tree. Behind the text runs the page
/// doodle at 15 % (Figma's `Frame 1184` fill is the page's image, three times
/// as strong as the page's 5 %): `ScreenBackground` draws it at 5 %, so the
/// card lays it over three times. Pass other art as [art] if a text-free
/// export of the card ever comes.
class PlayHubContinueBanner extends StatelessWidget {
  const PlayHubContinueBanner({
    super.key,
    required this.quiz,
    required this.onPlay,
    this.art,
  });

  /// The quiz to continue: its title and size are on the card.
  final Quiz quiz;

  /// What both buttons do; null disables them.
  final VoidCallback? onPlay;

  /// Text-free card art; null shows the plain fill.
  final AppImage? art;

  static const overline = 'READY FOR A CHALLENGE?';
  static const title = 'Continue your quiz';
  static const playLabel = 'Play now';

  /// The line under the title: "Intro to Computing Quiz · 20 questions".
  static String detailsOf(Quiz quiz) =>
      '${quiz.title} · ${countNoun(quiz.questionCount, 'question')}';

  /// The content starts 16 in from the card's edge, plus the 1 the border
  /// covers ([IllustratedCard] draws it over the padding).
  static const _inset = AppSpacing.md + IllustratedCard.borderWidth;

  /// Space between the three text lines (spec "Frame 1154": gap 4).
  static const _lineGap = AppSpacing.xxs;

  /// Space between the text and the gamepad button (spec "Frame 1155": gap
  /// 10; the design spreads them over 360, a narrow phone keeps this much).
  static const _buttonGap = 10.0;

  /// Space between the text row and "Play now": the row's 12 below and the
  /// button's 12 above (spec "Frame 1167" and "Frame 17").
  static const _rowGap = AppSpacing.xl;

  /// How many times the page doodle is laid over: the banner's 15 % over the
  /// page's 5 %.
  static const doodleLayers = 3;

  /// Edge of the gamepad button and its icon: Button/Medium's.
  static const gamepadSize = 40.0;
  static const gamepadIconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    return IllustratedCard(
      art: art,
      color: AppColors.plume500.fixedLight,
      borderColor: AppColors.plume300.fixedLight,
      // The doodle runs to the card's edges, so the content pads itself.
      padding: EdgeInsets.zero,
      child: _Doodle(
        child: Padding(
          padding: const EdgeInsets.all(_inset),
          child: _content(context),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    overline,
                    style: AppTypography.b3.copyWith(
                      color: colors.textSecondaryWhite,
                    ),
                  ),
                  const SizedBox(height: _lineGap),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimaryWhite,
                      ),
                    ),
                  ),
                  const SizedBox(height: _lineGap),
                  Text(
                    detailsOf(quiz),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondaryWhite,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _buttonGap),
            ExcludeSemantics(
              child: GestureDetector(
                key: const ValueKey('play-hub-gamepad'),
                behavior: HitTestBehavior.opaque,
                onTap: onPlay,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sage50.fixedLight,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadii.xs),
                    ),
                  ),
                  child: SizedBox.square(
                    dimension: gamepadSize,
                    child: Center(
                      child: Icon(
                        AppIcons.gamepad2,
                        size: gamepadIconSize,
                        color: colors.iconAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: _rowGap),
        _PlayNowButton(onPressed: onPlay),
      ],
    );
  }
}

/// The page doodle at the banner's strength: [PlayHubContinueBanner.doodleLayers]
/// `ScreenBackground`s over one another, none with a fill of its own (the card
/// is Plume-500 already), around [child].
class _Doodle extends StatelessWidget {
  const _Doodle({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    var doodle = child;
    for (var i = 0; i < PlayHubContinueBanner.doodleLayers; i++) {
      doodle = ScreenBackground(color: Colors.transparent, child: doodle);
    }
    return doodle;
  }
}

/// "Play now": the Large filled pill of `AppButton` in Plume-50 with a
/// Plume-500 label. Hovered and pressed it takes Plume-100; focused it gets
/// `AppButton`'s Plume focus ring; disabled it is the muted grey.
class _PlayNowButton extends StatelessWidget {
  const _PlayNowButton({required this.onPressed});

  final VoidCallback? onPressed;

  static const _label = PlayHubContinueBanner.playLabel;

  Color _background(Set<WidgetState> states) {
    if (states.contains(WidgetState.disabled)) {
      return AppColors.grey200.fixedLight;
    }
    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered)) {
      return AppColors.plume100.fixedLight;
    }
    return AppColors.plume50.fixedLight;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    // AppButton's own style (size, pill, focus ring, flat states) with this
    // button's colours; the AppButton itself is never built.
    final style = AppButton(
      label: _label,
      onPressed: onPressed,
      expand: true,
      tone: AppButtonTone.plume,
    ).buttonStyle(colors);
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: style.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(_background),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? colors.textGrey
                : colors.textAccent,
          ),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppButton.labelPadding),
          child: Text(_label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
