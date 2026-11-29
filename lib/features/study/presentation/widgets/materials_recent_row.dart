import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../data/models/material.dart';
import 'materials_format.dart';

/// A material under "Recently Created" (frame 92, "Frame 1164"): its kind's
/// icon, the title, "Created today" and a chevron, in the Home list card
/// (402×86 on the 428 frame).
///
/// The icon and the chevron are Plume-500, the accent icon colour the design
/// uses on these rows ([AppListRow] draws its own icons in Grey-900).
class MaterialsRecentRow extends StatelessWidget {
  const MaterialsRecentRow({
    super.key,
    required this.material,
    required this.now,
    required this.onTap,
  });

  final StudyMaterial material;

  /// The current time, for "Created yesterday".
  final DateTime now;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.iconAccent;
    return AppListRow(
      title: material.title,
      subtitle: createdLabel(material.createdAt, now),
      leading: SizedBox.square(
        dimension: AppListRow.leadingSlot,
        child: Center(
          child: Icon(
            materialIcon(material.kind),
            size: AppListRow.iconSize,
            color: accent,
          ),
        ),
      ),
      // Figma puts the chevron at the top of the row, level with the top of
      // the title line; the list card would centre it on that line, so the
      // padding below lifts it by the 4 that are left.
      trailing: Padding(
        padding: const EdgeInsets.only(
          bottom: AppListRow.titleLineHeight - AppListRow.iconSize,
        ),
        child: Icon(
          AppIcons.chevronRight,
          size: AppListRow.iconSize,
          color: accent,
        ),
      ),
      onTap: onTap,
    );
  }
}
