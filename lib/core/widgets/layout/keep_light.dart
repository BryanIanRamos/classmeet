import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_semantic_colors.dart';

/// Keeps [child]'s text and icon roles light in dark mode (D-53), for art
/// cards: their illustrations are light, so the copy on them stays dark.
/// Palette colours used directly inside take `.fixedLight` themselves.
class KeepLight extends StatelessWidget {
  const KeepLight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!AppBrightness.dark) return child;
    final theme = Theme.of(context);
    final colors = AppSemanticColors.fixedLight;
    return Theme(
      data: theme.copyWith(
        extensions: [colors],
        textTheme: theme.textTheme.apply(
          bodyColor: colors.textPrimary,
          displayColor: colors.textPrimary,
        ),
        iconTheme: theme.iconTheme.copyWith(color: colors.iconBlack),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.textPrimary),
        child: IconTheme.merge(
          data: IconThemeData(color: colors.iconBlack),
          child: child,
        ),
      ),
    );
  }
}
