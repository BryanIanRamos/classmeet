import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';

/// "By Ara Matias" under the reader's title block (D-35, INC-108): credits
/// whoever made a reviewer the student didn't, and opens their profile
/// (where the student can follow them). A 16 user glyph and B4 text in the
/// link colour, a 48 touch target.
class ReaderOwnerCredit extends StatelessWidget {
  const ReaderOwnerCredit({
    super.key,
    required this.ownerId,
    required this.ownerName,
  });

  final String ownerId;
  final String ownerName;

  static const _glyphSize = 16.0;

  /// "By Ara Matias".
  static String labelOf(String name) => 'By $name';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppTapTarget(
        child: Semantics(
          button: true,
          label: '${labelOf(ownerName)}. Opens their profile',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push(Routes.person(ownerId)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.user,
                  size: _glyphSize,
                  color: colors.textSecondaryAccent,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    labelOf(ownerName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.b4.copyWith(
                      color: colors.textSecondaryAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
