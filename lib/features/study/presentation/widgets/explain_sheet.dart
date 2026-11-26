import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/reader.dart';

/// Opens "Explain simply" (frame 91) for [text], the sentence picked in the
/// reader of [materialId], starting with [action] (Explain, or Example for
/// "Give an example"). A stub until task 6.6 builds the sheet.
Future<void> showExplainSheet(
  BuildContext context, {
  required String materialId,
  required String text,
  ExplainAction action = ExplainAction.explain,
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) => AppSheet(
      child: Text(
        text,
        style: AppTypography.b3.copyWith(
          color: sheetContext.colors.textSecondary,
        ),
      ),
    ),
  );
}
