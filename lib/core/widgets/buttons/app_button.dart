import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../layout/app_tap_target.dart';

/// Figma "Size" axis of the Design System Button (5248:660), with the
/// measurements of each size.
enum AppButtonSize {
  giant(
    height: 56,
    padding: AppSpacing.xl,
    iconSize: 24,
    textStyle: AppTypography.buttonGiant,
    outlineWidth: 1.5,
  ),
  large(
    height: 48,
    padding: AppSpacing.lg,
    iconSize: 24,
    textStyle: AppTypography.buttonLarge,
    outlineWidth: 1,
  ),
  medium(
    height: 40,
    padding: AppSpacing.md,
    iconSize: 24,
    textStyle: AppTypography.buttonMedium,
    outlineWidth: 1,
  ),
  small(
    height: 32,
    padding: AppSpacing.sm,
    iconSize: 24,
    textStyle: AppTypography.buttonSmall,
    outlineWidth: 1,
  ),
  tiny(
    height: 24,
    padding: AppSpacing.xs,
    iconSize: 16,
    textStyle: AppTypography.buttonTiny,
    outlineWidth: 1,
  );

  const AppButtonSize({
    required this.height,
    required this.padding,
    required this.iconSize,
    required this.textStyle,
    required this.outlineWidth,
  });

  /// Fixed height. Icon-only buttons are square.
  final double height;

  /// Horizontal padding between the edge and the content.
  final double padding;

  final double iconSize;
  final TextStyle textStyle;

  /// Border width of the outline style. The screens draw 1.5 on the giant
  /// buttons (95, 3.1) and 1 on the large ones (91, 116, 118, 129, 132); the
  /// DS sheet's 1.5 on every size is the kit's (INC-6).
  final double outlineWidth;
}

/// Figma "Style" axis of the Design System Button.
enum AppButtonStyle { filled, outline, clear }

/// Colour family of a button. Sage is the default (Home 8); screens also use
/// Plume (95 "Continue with Carsu", 92, 119, 122), Talon (13.1 "Join"), Sky
/// (14) and Neutral grey (the outline buttons of 91, 116, 118 and 129). Each
/// tone applies the DS state pattern with its own ramp. The palette has no
/// Plume-700/900, so a Plume button keeps Plume-500 when hovered or pressed
/// (INC-12). The one Sky button (14 "Answer survey") is Sky-900, so white text
/// passes contrast (Sky-500 would not); nothing is darker, so it keeps Sky-900
/// when hovered or pressed.
enum AppButtonTone {
  sage(
    AppColors.sage500,
    AppColors.sage700,
    AppColors.sage900,
    AppColors.sage300,
    AppColors.sage50,
    AppColors.sage100,
  ),
  plume(
    AppColors.plume500,
    AppColors.plume500,
    AppColors.plume500,
    AppColors.plume300,
    AppColors.plume50,
    AppColors.plume100,
  ),
  talon(
    AppColors.talon500,
    AppColors.talon700,
    AppColors.talon900,
    AppColors.talon300,
    AppColors.talon50,
    AppColors.talon100,
  ),

  /// Talon with an ink (Grey-900) label on the filled style (CF1 "Join
  /// class"): white on Talon-500 fails contrast. 13.1's "Join" keeps
  /// [talon]'s white label, as drawn.
  talonInk(
    AppColors.talon500,
    AppColors.talon700,
    AppColors.talon900,
    AppColors.talon300,
    AppColors.talon50,
    AppColors.talon100,
    darkLabel: true,
  ),
  sky(
    AppColors.sky900,
    AppColors.sky900,
    AppColors.sky900,
    AppColors.sky300,
    AppColors.sky50,
    AppColors.sky100,
  ),

  /// Grey-500, for the secondary outline buttons of sheets (91 "Give an
  /// example" / "Even simpler": Grey-500 border and label on white).
  neutral(
    AppColors.grey500,
    AppColors.grey600,
    AppColors.grey900,
    AppColors.grey300,
    AppColors.grey50,
    AppColors.grey100,
  );

  const AppButtonTone(
    this.base,
    this.hovered,
    this.pressed,
    this.focusRing,
    this.tint,
    this.pressedTint, {
    this.darkLabel = false,
  });

  /// Filled background, outline border, and outline/clear label.
  final Color base;

  /// Filled background when hovered / pressed.
  final Color hovered;
  final Color pressed;

  /// Focus ring.
  final Color focusRing;

  /// Outline/clear background when hovered / pressed.
  final Color tint;
  final Color pressedTint;

  /// A filled button's label is Grey-900 rather than white.
  final bool darkLabel;
}

/// How a disabled filled button looks. The DS shows [muted]; Talon credits
/// (14) keeps a claimed reward in its colours ([toned], "Reward claimed") and
/// shows a locked quest on Grey-50 ([light], "Complete 7 days to unlock").
/// Outline and clear buttons always use the muted look.
enum AppButtonDisabledLook {
  /// Grey-200 fill, grey label (DS).
  muted,

  /// The tone's own fill and white label: done, not unavailable.
  toned,

  /// Grey-50 fill, grey label.
  light,
}

/// The ClassMeet button: [AppButtonSize] × [AppButtonStyle], with a label and
/// optional leading and trailing icons, or icon-only with [AppButton.icon].
///
/// Pass a null [onPressed] to disable it. States (hover, focus, press,
/// disabled) follow the Design System pattern; pass a
/// [statesController] to show a state without interaction (galleries,
/// goldens).
///
/// Geometry is from the DS component. Colours and the pill radius are from
/// the screens (Home 8, "Continue studying": Sage-500, white Button/Large,
/// radius 32), because the DS sheet still shows the UI kit's blue. The hover,
/// press, focus and disabled steps apply the DS pattern in the Sage palette;
/// confirm them after the harvest (task 1.4, INC-6).
class AppButton extends StatelessWidget {
  /// A button with a [label] and optional icons on either side.
  const AppButton({
    super.key,
    required String this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.style = AppButtonStyle.filled,
    this.tone = AppButtonTone.sage,
    this.leadingIcon,
    this.trailingIcon,
    this.expand = false,
    this.statesController,
    this.disabledLook = AppButtonDisabledLook.muted,
  }) : icon = null,
       semanticLabel = null;

  /// A square, icon-only button. [semanticLabel] is read by screen readers.
  const AppButton.icon({
    super.key,
    required IconData this.icon,
    required String this.semanticLabel,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.style = AppButtonStyle.filled,
    this.tone = AppButtonTone.sage,
    this.statesController,
    this.disabledLook = AppButtonDisabledLook.muted,
  }) : label = null,
       leadingIcon = null,
       trailingIcon = null,
       expand = false;

  /// Inside the label's sides, as in the DS "Text" wrapper.
  static const labelPadding = AppSpacing.xs;

  /// Width of the focus ring, drawn inside the edge.
  static const focusBorderWidth = 3.0;

  /// Horizontal padding of an [expand]ed button, whose label is centred in
  /// the full width anyway: the label gets the room before it ellipsizes
  /// (91's two buttons side by side at 360).
  static const expandedPadding = AppSpacing.xxs;

  final String? label;
  final IconData? icon;
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final AppButtonSize size;
  final AppButtonStyle style;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  /// Stretch to the full available width, as in the Home hero card.
  final bool expand;

  final WidgetStatesController? statesController;

  final AppButtonTone tone;

  /// The disabled look of a filled button (a null [onPressed]).
  final AppButtonDisabledLook disabledLook;

  bool get _iconOnly => icon != null;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: onPressed,
      statesController: statesController,
      style: buttonStyle(context.colors),
      child: _content(),
    );
    // Below 48 the touch target and node grow to 48 (13.3).
    final target = size.height < kMinInteractiveDimension
        ? AppTapTarget(child: button)
        : button;
    return expand ? SizedBox(width: double.infinity, child: target) : target;
  }

  /// The resolved [ButtonStyle]; public so tests can check each state.
  ButtonStyle buttonStyle(AppSemanticColors colors) {
    final height = size.height;
    return ButtonStyle(
      textStyle: WidgetStatePropertyAll(size.textStyle),
      backgroundColor: WidgetStateProperty.resolveWith(_background),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => _foreground(states, colors),
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (states) => _foreground(states, colors),
      ),
      iconSize: WidgetStatePropertyAll(size.iconSize),
      side: WidgetStateProperty.resolveWith(_side),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.xxl)),
        ),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: _iconOnly
              ? 0
              : expand
              ? expandedPadding
              : size.padding,
        ),
      ),
      minimumSize: WidgetStatePropertyAll(Size.square(height)),
      maximumSize: WidgetStatePropertyAll(
        _iconOnly ? Size.square(height) : Size(double.infinity, height),
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
    );
  }

  Color _background(Set<WidgetState> states) {
    final disabled = states.contains(WidgetState.disabled);
    final pressed = states.contains(WidgetState.pressed);
    final hovered = states.contains(WidgetState.hovered);
    return switch (style) {
      AppButtonStyle.filled when disabled => switch (disabledLook) {
        AppButtonDisabledLook.muted => AppColors.grey200,
        AppButtonDisabledLook.toned => tone.base,
        AppButtonDisabledLook.light => AppColors.grey50,
      },
      AppButtonStyle.filled when pressed => tone.pressed,
      AppButtonStyle.filled when hovered => tone.hovered,
      AppButtonStyle.filled => tone.base,
      _ when disabled => Colors.transparent,
      _ when pressed => tone.pressedTint,
      _ when hovered => tone.tint,
      _ => Colors.transparent,
    };
  }

  Color _foreground(Set<WidgetState> states, AppSemanticColors colors) {
    if (states.contains(WidgetState.disabled)) {
      final toned =
          style == AppButtonStyle.filled &&
          disabledLook == AppButtonDisabledLook.toned;
      if (!toned) return colors.textGrey;
      return tone.darkLabel ? colors.textPrimary : colors.textPrimaryWhite;
    }
    if (style == AppButtonStyle.filled) {
      return tone.darkLabel ? colors.textPrimary : colors.textPrimaryWhite;
    }
    return tone == AppButtonTone.sage ? colors.textSecondaryAccent : tone.base;
  }

  BorderSide _side(Set<WidgetState> states) {
    final outline = style == AppButtonStyle.outline;
    if (states.contains(WidgetState.disabled)) {
      return outline
          ? BorderSide(color: AppColors.grey200, width: size.outlineWidth)
          : BorderSide.none;
    }
    if (states.contains(WidgetState.focused)) {
      return BorderSide(color: tone.focusRing, width: focusBorderWidth);
    }
    return outline
        ? BorderSide(color: tone.base, width: size.outlineWidth)
        : BorderSide.none;
  }

  Widget _content() {
    if (icon case final icon?) {
      return Icon(icon, semanticLabel: semanticLabel);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadingIcon case final leading?) Icon(leading),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: labelPadding),
            child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        if (trailingIcon case final trailing?) Icon(trailing),
      ],
    );
  }
}
