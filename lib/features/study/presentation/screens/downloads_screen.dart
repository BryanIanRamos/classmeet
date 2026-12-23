import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/offline_pack.dart';
import '../../application/downloads_controller.dart';
import '../../application/study_materials_providers.dart';
import '../widgets/classes_row.dart' show ClassTone;
import '../widgets/downloads_note.dart';
import '../widgets/downloads_pack_card.dart';
import '../widgets/downloads_remove_sheet.dart';
import '../widgets/downloads_storage_card.dart';

/// Downloads (frame 90, `/study/downloads`): a back bar, "Storage used" with
/// its bar, "Downloaded packs", a card per pack, a line, the two download
/// settings and the info note, in a column with 16 around it and between its
/// parts.
///
/// The packs and the storage come from [studyPacksProvider] and
/// [studyStorageProvider], the providers My Materials (92) shows its offline
/// card from; the settings and the removals are [DownloadsController]'s. The
/// parts load on their own:
///
/// - While the packs or the storage still load, a loader fills the page under
///   the back bar. If the packs fail, an [ErrorState] replaces the whole page
///   and its retry reloads the packs, the storage and the settings.
/// - If only the storage fails, its card is left out: the page does not need it.
/// - If the settings load slowly, a small loader stands where the two rows go.
///   If they fail, an [ErrorState] with its own retry stands there instead
///   (the rows hidden, the line and the note kept): rows hidden without a word
///   would leave the user asking where the settings went, and the toggles
///   cannot be shown without their real values.
/// - With no packs an [EmptyState] stands in the list's place; the storage, the
///   settings and the note stay.
///
/// Each pack opens a small sheet to remove it ([DownloadsRemoveSheet],
/// provisional: the design has a chevron and no detail screen). The toggles
/// change at once and are saved in the background; a failed save puts the
/// toggle back and says so above the note.
///
/// Back pops, or goes to My Materials when nothing is under the screen (a deep
/// link). The empty and error copy is provisional (GAP-21).
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  static const title = 'Downloads';

  /// Space around the page and between its parts (spec 90, "Frame 1147":
  /// padding 16, gap 16).
  static const gap = AppSpacing.md;

  /// Gap between the pack cards (spec 90, "Frame 1252": gap 8).
  static const packGap = AppSpacing.xs;

  /// Height of the line under the packs (spec 90: a 1 stroke).
  static const dividerHeight = 1.0;

  /// Copy. The empty and error texts are provisional (GAP-21).
  static const packsHeading = 'Downloaded packs';
  static const emptyTitle = 'No downloads yet';
  static const emptyMessage = 'Packs you download will be listed here.';
  static const wifiTitle = 'Download on Wi-Fi only';
  static const wifiDescription = 'Avoid using mobile data';
  static const autoTitle = 'Auto-download new reviewers';
  static const autoDescription = 'Save new course materials automatically';
  static const settingsErrorTitle = "Couldn't load your settings";
  static const saveFailedTitle = "Couldn't save your change";
  static const saveFailedMessage =
      'Your download settings were not changed. Please try again.';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.study);
    }
  }

  /// A load that has ended in an error (a retry in progress is not one).
  static bool _failed(AsyncValue<Object?> load) =>
      load.hasError && !load.isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(studyPacksProvider);
    final storage = ref.watch(studyStorageProvider);
    final state = ref.watch(downloadsControllerProvider);
    final controller = ref.read(downloadsControllerProvider.notifier);

    final Widget body;
    if (_failed(packs)) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(onRetry: controller.reloadAll),
        ),
      );
    } else if (!packs.hasValue || (!storage.hasValue && !_failed(storage))) {
      body = const Center(child: AppLoader());
    } else {
      body = _DownloadsContent(
        // A removed pack leaves the list at once, before the reload.
        packs: [
          for (final pack in packs.requireValue)
            if (!state.removed.contains(pack.id)) pack,
        ],
        storage: _failed(storage) ? null : storage.value,
        state: state,
        controller: controller,
        onOpenPack: (pack, tone) {
          controller.clearRemoveFailure(pack.id);
          unawaited(showDownloadsRemoveSheet(context, pack: pack, tone: tone));
        },
      );
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppNavbarTop(title: title, onBack: () => _back(context)),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// The page once the packs are known: everything under the back bar. It
/// scrolls when the phone is too short, and the last part clears the system
/// navigation bar.
class _DownloadsContent extends StatelessWidget {
  const _DownloadsContent({
    required this.packs,
    required this.storage,
    required this.state,
    required this.controller,
    required this.onOpenPack,
  });

  final List<OfflinePack> packs;

  /// Null leaves the storage card out.
  final StorageUsage? storage;
  final DownloadsState state;
  final DownloadsController controller;
  final void Function(OfflinePack pack, ClassTone tone) onOpenPack;

  @override
  Widget build(BuildContext context) {
    const gap = DownloadsScreen.gap;
    final usage = storage;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        gap,
        gap,
        gap,
        gap + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (usage != null) ...[
            DownloadsStorageCard(usage: usage),
            const SizedBox(height: gap),
          ],
          const SectionHeader(title: DownloadsScreen.packsHeading),
          const SizedBox(height: gap),
          if (packs.isEmpty)
            const EmptyState(
              title: DownloadsScreen.emptyTitle,
              message: DownloadsScreen.emptyMessage,
            )
          else
            for (var i = 0; i < packs.length; i++) ...[
              if (i > 0) const SizedBox(height: DownloadsScreen.packGap),
              DownloadsPackCard(
                key: ValueKey('download-pack-${packs[i].id}'),
                pack: packs[i],
                tone: downloadsToneAt(i),
                onTap: () => onOpenPack(packs[i], downloadsToneAt(i)),
              ),
            ],
          // The line is the foot of the list's block: 16 of padding, then a 1
          // stroke, then the page's gap (spec 90, "Frame 1250").
          const SizedBox(height: gap),
          const SizedBox(
            key: ValueKey('downloads-divider'),
            height: DownloadsScreen.dividerHeight,
            child: ColoredBox(color: AppColors.grey200),
          ),
          const SizedBox(height: gap),
          _Settings(state: state, controller: controller),
          const SizedBox(height: gap),
          const DownloadsNote(),
        ],
      ),
    );
  }
}

/// The two settings, or what stands in for them while they load or after they
/// failed to load, and the notice of a failed save under them.
class _Settings extends StatelessWidget {
  const _Settings({required this.state, required this.controller});

  final DownloadsState state;
  final DownloadsController controller;

  /// The height the two rows take (spec 90: 40 + 16 + 40), kept by the loader
  /// so the note does not jump when they arrive.
  static double get rowsHeight =>
      AppToggleRowSize.medium.height * 2 + DownloadsScreen.gap;

  @override
  Widget build(BuildContext context) {
    return switch (state.settingsStatus) {
      DownloadSettingsStatus.loading => SizedBox(
        height: rowsHeight,
        child: const Center(child: AppLoader(size: AppLoaderSize.small)),
      ),
      DownloadSettingsStatus.failed => ErrorState(
        title: DownloadsScreen.settingsErrorTitle,
        onRetry: controller.reloadSettings,
      ),
      DownloadSettingsStatus.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppToggleRow(
            size: AppToggleRowSize.medium,
            title: DownloadsScreen.wifiTitle,
            caption: DownloadsScreen.wifiDescription,
            value: state.settings.wifiOnly,
            onChanged: controller.setWifiOnly,
          ),
          const SizedBox(height: DownloadsScreen.gap),
          AppToggleRow(
            size: AppToggleRowSize.medium,
            title: DownloadsScreen.autoTitle,
            caption: DownloadsScreen.autoDescription,
            value: state.settings.autoDownload,
            onChanged: controller.setAutoDownload,
          ),
          if (state.saveFailed) ...[
            const SizedBox(height: DownloadsScreen.gap),
            AppAlert(
              title: DownloadsScreen.saveFailedTitle,
              message: DownloadsScreen.saveFailedMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
              onClose: controller.dismissSaveFailure,
            ),
          ],
        ],
      ),
    };
  }
}
