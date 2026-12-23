import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// What "Change photo" on Edit profile does.
enum ProfilePhotoAction {
  camera('Take photo', AppIcons.camera),
  gallery('Choose from gallery', AppIcons.images),
  remove('Remove photo', AppIcons.trash2);

  const ProfilePhotoAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Asks where the new picture comes from, or to remove it ([canRemove]
/// when there is one); null when the sheet is closed.
Future<ProfilePhotoAction?> showProfilePhotoActions(
  BuildContext context, {
  required bool canRemove,
}) => showAppSheet<ProfilePhotoAction>(
  context,
  builder: (_) => ProfilePhotoSheet(canRemove: canRemove),
);

/// The "Profile photo" sheet (GAP-72, no frame): a plain [AppListRow] per
/// action, as the reviewer's "Add photo" sheet.
class ProfilePhotoSheet extends StatelessWidget {
  const ProfilePhotoSheet({super.key, required this.canRemove});

  final bool canRemove;

  static const title = 'Profile photo';

  @override
  Widget build(BuildContext context) => AppSheet(
    title: title,
    onClose: () => Navigator.pop(context),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final action in ProfilePhotoAction.values)
          if (action != ProfilePhotoAction.remove || canRemove)
            AppListRow(
              key: ValueKey(action),
              style: AppListRowStyle.plain,
              leadingIcon: action.icon,
              title: action.label,
              onTap: () => Navigator.pop(context, action),
            ),
      ],
    ),
  );
}
