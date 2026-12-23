import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// What the "more" button of a question in the manual quiz editor offers
/// (D-41).
enum ManualQuestionAction {
  moveUp('Move up', AppIcons.arrowUp),
  moveDown('Move down', AppIcons.arrowDown),
  remove('Remove question', AppIcons.trash2);

  const ManualQuestionAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Opens the actions of question [number] and returns the one picked, or
/// null when the sheet is closed. Moving is offered only where the question
/// can go.
Future<ManualQuestionAction?> showManualQuestionActions(
  BuildContext context, {
  required int number,
  required bool canMoveUp,
  required bool canMoveDown,
}) => showAppSheet<ManualQuestionAction>(
  context,
  builder: (_) => ManualQuestionActionsSheet(
    number: number,
    canMoveUp: canMoveUp,
    canMoveDown: canMoveDown,
  ),
);

/// The sheet of a question's actions (D-41; no frame, INC-113): an
/// [AppSheet] titled "Question 2" with a close button, and a plain
/// [AppListRow] per action (glyph, label).
class ManualQuestionActionsSheet extends StatelessWidget {
  const ManualQuestionActionsSheet({
    super.key,
    required this.number,
    required this.canMoveUp,
    required this.canMoveDown,
  });

  final int number;
  final bool canMoveUp;
  final bool canMoveDown;

  @override
  Widget build(BuildContext context) {
    final actions = [
      if (canMoveUp) ManualQuestionAction.moveUp,
      if (canMoveDown) ManualQuestionAction.moveDown,
      ManualQuestionAction.remove,
    ];
    return AppSheet(
      title: 'Question $number',
      onClose: () => Navigator.pop(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final action in actions)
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
}
