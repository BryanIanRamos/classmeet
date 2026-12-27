import 'package:flutter/widgets.dart';

import '../../theme/app_colors.dart';

/// Dims [child] in dark mode (D-53), for art cards: their art and fill stay
/// light (`KeepLight`), so in dark mode the whole card, copy included, is
/// darkened to [brightness] and no longer glows on the dark page.
class DimInDark extends StatelessWidget {
  const DimInDark({super.key, required this.child});

  final Widget child;

  /// How bright a card is in dark mode, as a share of its light self.
  static const brightness = 0.7;

  static const _dim = ColorFilter.matrix([
    brightness, 0, 0, 0, 0, //
    0, brightness, 0, 0, 0, //
    0, 0, brightness, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) => AppBrightness.dark
      ? ColorFiltered(colorFilter: _dim, child: child)
      : child;
}
