import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/classroom.dart';

/// A person on a class's People tab (CF6): a 36 Sage-100 avatar with the
/// user glyph, the name over the caption ("BSIT 2A", "Teacher · CSU"), and
/// for a classmate where the student stands with them: "Add friend" (a
/// small filled button), or "Friends" / "Requested" (an outline pill that
/// does nothing, GAP-63).
///
/// 12 between avatar and text. Lo-fi type (INC-86): name B4 semibold (drawn
/// 14/600), caption C1 Grey-500 (drawn 12); the pill padded 7/12 in a 1
/// Grey-300 outline, radius 16, C1 semibold Grey-900.
class ClassMemberRow extends StatelessWidget {
  const ClassMemberRow({
    super.key,
    required this.member,
    this.friendship,
    this.onAddFriend,
  });

  final ClassMember member;

  /// The friendship to show (a classmate's); null for the teacher.
  final Friendship? friendship;

  /// "Add friend"; null while the request is on its way.
  final VoidCallback? onAddFriend;

  static const addFriendLabel = 'Add friend';
  static const friendsLabel = 'Friends';
  static const requestedLabel = 'Requested';
  static const avatarSize = 36.0;
  static const _glyphSize = 18.0;
  static const _pillPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.sm,
    vertical: 7,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: const BoxDecoration(
            color: AppColors.sage100,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            AppIcons.user,
            size: _glyphSize,
            color: colors.iconAccent,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.name,
                style: AppTypography.b4.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                member.caption,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        ...switch (friendship) {
          null => const <Widget>[],
          Friendship.none => [
            const SizedBox(width: AppSpacing.sm),
            AppButton(
              label: addFriendLabel,
              size: AppButtonSize.small,
              onPressed: onAddFriend,
            ),
          ],
          Friendship.friends => [
            const SizedBox(width: AppSpacing.sm),
            _pill(context, friendsLabel),
          ],
          Friendship.requested => [
            const SizedBox(width: AppSpacing.sm),
            _pill(context, requestedLabel),
          ],
        },
      ],
    );
  }

  Widget _pill(BuildContext context, String label) => Container(
    padding: _pillPadding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadii.md),
      border: Border.all(color: AppColors.grey300),
    ),
    child: Text(
      label,
      style: AppTypography.c1.copyWith(
        color: context.colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
