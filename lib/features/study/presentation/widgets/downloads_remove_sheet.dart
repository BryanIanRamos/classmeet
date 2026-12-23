import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/offline_pack.dart';
import '../../application/downloads_controller.dart';
import 'classes_row.dart' show ClassTone;
import 'downloads_pack_card.dart';

/// Opens the sheet that offers to remove [pack] from the device, with the pack
/// in the [tone] of its card. It closes itself once the pack is removed, or
/// when the user keeps it or dismisses it.
Future<void> showDownloadsRemoveSheet(
  BuildContext context, {
  required OfflinePack pack,
  required ClassTone tone,
}) {
  return showAppSheet<void>(
    context,
    builder: (_) => DownloadsRemoveSheet(pack: pack, tone: tone),
  );
}

/// What a tap on a pack of Downloads opens: "Remove this download?" with the
/// pack (its icon, title, contents and size), a line on what removing it
/// means, "Remove download" and "Keep".
///
/// Provisional: the design (90) has a chevron on each pack and no detail
/// screen, so this sheet is the least a tap can do. It is built like the other
/// answer sheets (129): an [AppSheet] with the pack on a card, a Large filled
/// button and a Large neutral outline button 12 apart.
///
/// "Remove download" runs [DownloadsController.removePack] and the sheet shows
/// it: both buttons wait and the label reads "Removing…". The sheet closes when
/// the removal is done, whichever sheet started it. A failure leaves the sheet
/// open with an error notice and the button works again. Closing the sheet or
/// leaving the screen meanwhile does not stop the removal: the controller
/// finishes it and reloads the lists.
class DownloadsRemoveSheet extends ConsumerStatefulWidget {
  const DownloadsRemoveSheet({
    super.key,
    required this.pack,
    required this.tone,
  });

  final OfflinePack pack;
  final ClassTone tone;

  /// Copy of the sheet. Provisional.
  static const title = 'Remove this download?';
  static const note =
      "You won't be able to read it offline until you download it again.";
  static const removeLabel = 'Remove download';
  static const removingLabel = 'Removing…';
  static const keepLabel = 'Keep';
  static const failedTitle = 'Could not remove this download';
  static const failedMessage = 'Please check your connection and try again.';

  @override
  ConsumerState<DownloadsRemoveSheet> createState() =>
      _DownloadsRemoveSheetState();
}

class _DownloadsRemoveSheetState extends ConsumerState<DownloadsRemoveSheet> {
  DownloadsController get _controller =>
      ref.read(downloadsControllerProvider.notifier);

  void _remove() {
    unawaited(_controller.removePack(widget.pack.id));
  }

  /// Closes the sheet, once. A sheet that is already on its way out is not the
  /// current route any more, and a second pop would take the screen under it.
  void _close() {
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.pack.id;
    final (:busy, :failed) = ref.watch(
      downloadsControllerProvider.select(
        (s) => (
          busy: s.removing.contains(id),
          failed: s.removeFailed.contains(id),
        ),
      ),
    );
    ref.listen(
      downloadsControllerProvider.select((s) => s.removed.contains(id)),
      (_, removed) {
        if (removed) _close();
      },
    );
    return AppSheet(
      title: DownloadsRemoveSheet.title,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            label: busy
                ? DownloadsRemoveSheet.removingLabel
                : DownloadsRemoveSheet.removeLabel,
            expand: true,
            onPressed: busy ? null : _remove,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: DownloadsRemoveSheet.keepLabel,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            expand: true,
            onPressed: busy ? null : _close,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: DownloadsPackInfo(
              pack: widget.pack,
              tone: widget.tone,
              readable: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            DownloadsRemoveSheet.note,
            style: AppTypography.c1.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          if (failed) ...[
            const SizedBox(height: AppSpacing.sm),
            const AppAlert(
              title: DownloadsRemoveSheet.failedTitle,
              message: DownloadsRemoveSheet.failedMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
          ],
        ],
      ),
    );
  }
}
