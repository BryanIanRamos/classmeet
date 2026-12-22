import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/owl_colors.dart';
import '../../../../data/models/mascot.dart';
import 'owl_copy.dart';

/// One colour the owl can wear (D-44): a feather colour or an accent, as a
/// circle. The worn one has a Sage ring; a locked one is faded with a lock
/// and ignores taps.
class OwlSwatch extends StatelessWidget {
  const OwlSwatch({
    super.key,
    required this.piece,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  /// An [OwlFeathers] or an [OwlAccent].
  final OwlPiece piece;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  /// The circle, which is also its tap target.
  static const size = 48.0;
  static const ringWidth = 3.0;

  /// The gap between the ring and the colour.
  static const ringGap = 3.0;
  static const lockSize = 18.0;

  /// How much of a locked colour shows.
  static const lockedOpacity = 0.35;

  /// The colour it shows.
  static Color colorOf(OwlPiece piece) => switch (piece) {
    final OwlFeathers f => (OwlColors.feathers[f.name] ?? OwlColors.ocean).base,
    final OwlAccent a => OwlColors.accents[a.name] ?? OwlColors.ink,
    _ => OwlColors.ink,
  };

  @override
  Widget build(BuildContext context) {
    final label = locked ? OwlCopy.lockedOf(piece) : OwlCopy.pieceOf(piece);
    return Semantics(
      button: true,
      selected: selected,
      enabled: !locked,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: locked ? null : onTap,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(ringGap),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.sage500 : AppColors.grey200,
                width: selected ? ringWidth : 1,
              ),
            ),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: locked
                    ? colorOf(piece).withValues(alpha: lockedOpacity)
                    : colorOf(piece),
              ),
              child: locked
                  ? const Icon(
                      AppIcons.lockKeyhole,
                      size: lockSize,
                      color: AppColors.grey600,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
