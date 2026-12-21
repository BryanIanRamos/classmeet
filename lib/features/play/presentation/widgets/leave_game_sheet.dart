import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// "Leave the match?" with Stay and Leave, asked before a game that is still
/// on is left (no frame draws it; the copy is the app's own). [body] says
/// what leaving costs. True when the user leaves; Stay, the scrim or Back
/// keep the game.
Future<bool> showLeaveGameSheet(
  BuildContext context, {
  required String title,
  required String body,
  String leaveLabel = LeaveGameSheet.defaultLeaveLabel,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) =>
          LeaveGameSheet(title: title, body: body, leaveLabel: leaveLabel),
    ) ??
    false;

class LeaveGameSheet extends StatelessWidget {
  const LeaveGameSheet({
    super.key,
    required this.title,
    required this.body,
    this.leaveLabel = LeaveGameSheet.defaultLeaveLabel,
  });

  final String title;
  final String body;
  final String leaveLabel;

  static const stayLabel = 'Stay';
  static const defaultLeaveLabel = 'Leave';

  static const leaveKey = ValueKey('leave-game');
  static const stayKey = ValueKey('leave-game-stay');

  @override
  Widget build(BuildContext context) => AppSheet(
    title: title,
    footer: Row(
      children: [
        Expanded(
          child: AppButton(
            key: stayKey,
            label: stayLabel,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            expand: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppButton(
            key: leaveKey,
            label: leaveLabel,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    ),
    child: Text(
      body,
      style: AppTypography.b3.copyWith(color: context.colors.textSecondary),
    ),
  );
}
