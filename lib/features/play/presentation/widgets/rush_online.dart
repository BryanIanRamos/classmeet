import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../application/semester_rush_controller.dart';
import 'rush_board.dart';
import 'rush_copy.dart';
import 'rush_panels.dart';

/// What the match waits for online (D-36): "Mika is choosing" with the
/// seconds they have left, what they are doing, and the rule past the
/// clock. Answering, everyone still out is listed.
class RushWaitPanel extends StatelessWidget {
  const RushWaitPanel({super.key, required this.state});

  final RushState state;

  static Key personKey(String id) => ValueKey('rush-waiting-$id');

  static const _markSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wait = state.waiting;
    final m = state.match;
    final ids = wait?.ids ?? const <String>[];
    return RushPanel(
      title: RushCopy.waitTitle(m, wait),
      body: RushCopy.waitBody(wait?.kind),
      seconds: wait?.secondsLeft,
      note: wait == null ? null : RushCopy.waitLimitNote,
      children: [
        if (ids.length > 1)
          for (final id in ids)
            MergeSemantics(
              key: personKey(id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  children: [
                    RushToken(match: m, id: id),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        RushCopy.who(m, id),
                        style: AppTypography.b3.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      AppIcons.hourglass,
                      size: _markSize,
                      color: colors.iconGrey,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      RushCopy.stillAnswering,
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// "You're away" (D-36): the user missed two turns, so a computer plays
/// for them until "I'm back".
class RushAwayPanel extends StatelessWidget {
  const RushAwayPanel({super.key, required this.onBack});

  final VoidCallback onBack;

  static const backKey = ValueKey('rush-im-back');

  @override
  Widget build(BuildContext context) => RushPanel(
    title: RushCopy.awayTitle,
    body: RushCopy.awayBody,
    children: [
      AppButton(
        key: backKey,
        label: RushCopy.imBackLabel,
        expand: true,
        onPressed: onBack,
      ),
    ],
  );
}

/// "Leave the match?" with Stay and Leave: true when the user leaves.
/// [body] says what leaving costs (Semester Rush's by default).
Future<bool> showRushLeaveSheet(
  BuildContext context, {
  String body = RushCopy.leaveBody,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) => RushLeaveSheet(body: body),
    ) ??
    false;

class RushLeaveSheet extends StatelessWidget {
  const RushLeaveSheet({super.key, this.body = RushCopy.leaveBody});

  final String body;

  static const leaveKey = ValueKey('rush-leave-match');
  static const stayKey = ValueKey('rush-stay');

  @override
  Widget build(BuildContext context) => AppSheet(
    title: RushCopy.leaveTitle,
    footer: Row(
      children: [
        Expanded(
          child: AppButton(
            key: stayKey,
            label: RushCopy.stayLabel,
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
            label: RushCopy.leaveMatchLabel,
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
