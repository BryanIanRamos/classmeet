import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/material.dart';
import '../../../../data/models/offline_pack.dart';
import '../../application/study_materials_providers.dart';
import 'materials_format.dart';
import 'materials_hero_card.dart';
import 'materials_in_progress_card.dart';
import 'materials_offline_card.dart';
import 'materials_recent_row.dart';
import 'materials_tool_tiles.dart';

/// The My Materials tab of Study (frame 92): the "Create something new" card,
/// "Browse by tool", "In Progress", "Recently Created" and "Downloaded for
/// offline", on the screen background under the tab bar.
///
/// The tool counts need [studyLibraryProvider]: while it loads the tab shows a
/// loader, and if it fails an [ErrorState] whose retry reloads everything. With
/// an empty library the hero and the tiles stay (counts 0). Each other section
/// has its own provider and is hidden while it loads, fails or is empty
/// (GAP-21: the design has no empty copy). Pull down to refresh; the tab also
/// reloads when the user comes back from a screen it opened (the reader moves
/// progress, Downloads removes packs).
///
/// Navigation: "Create material" → Create (121, INC-2), a tile or its "View
/// all" → the study tools placeholder (GAP-12), an In Progress card → the
/// reader, a recent reviewer → the reader, a mind map → the reader's Visual
/// tab, a quiz or a flashcard set → the study tools placeholder, and the
/// offline header, its "View all" and "Manage downloads" → Downloads (90).
class MaterialsTab extends ConsumerWidget {
  const MaterialsTab({super.key});

  /// Space between the parts of the page (spec 92, "Frame 1147": gap 16).
  static const _gap = AppSpacing.md;

  /// The hero and the list cards are 402 wide, 4 wider than the section
  /// headers, the tiles and the offline card (394, spec 92). The page padding
  /// is reduced by this much and the narrower items get it back.
  static const _overhang = AppSpacing.xxs;

  /// The most cards shown under "In Progress" and "Recently Created" (the
  /// design shows one and two).
  static const listLimit = 3;

  static Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _overhang),
    child: child,
  );

  /// Pushes [route]. When the user comes back, the page reloads what it shows.
  Future<void> _open(BuildContext context, WidgetRef ref, String route) async {
    await context.push<Object?>(route);
    if (context.mounted) invalidateStudyMaterials(ref.invalidate);
  }

  Future<void> _refresh(WidgetRef ref) async {
    invalidateStudyMaterials(ref.invalidate);
    await Future.wait([
      _settled(ref.read(studyLibraryProvider.future)),
      _settled(ref.read(studyInProgressProvider.future)),
      _settled(ref.read(studyRecentProvider.future)),
      _settled(ref.read(studyPacksProvider.future)),
      _settled(ref.read(studyStorageProvider.future)),
    ]);
  }

  /// Waits for [load]; a failure is shown by the section that needs it.
  static Future<void> _settled(Future<Object?> load) async {
    try {
      await load;
    } on Object {
      // The tab shows the failure through the provider's state.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(studyLibraryProvider);
    final materials = library.value;
    if (materials == null) {
      if (library.isLoading || !library.hasError) {
        return const Center(child: AppLoader());
      }
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(onRetry: () => _refresh(ref)),
        ),
      );
    }

    final now = ref.watch(clockProvider)();
    final inProgress = _first(ref.watch(studyInProgressProvider).value);
    final recent = _first(ref.watch(studyRecentProvider).value);
    final packs = ref.watch(studyPacksProvider).value ?? const <OfflinePack>[];
    final usedBytes = ref.watch(studyStorageProvider).value?.usedBytes;
    final counts = {
      for (final kind in MaterialKind.values)
        kind: materials.where((m) => m.kind == kind).length,
    };

    void open(String route) => _open(context, ref, route);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        // Pulling works even when everything fits (the empty library).
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md - _overhang,
          vertical: AppSpacing.md,
        ),
        children: [
          MaterialsHeroCard(onCreate: () => open(Routes.create)),
          const SizedBox(height: _gap),
          _inset(
            SectionHeader(
              title: 'Browse by tool',
              actionLabel: 'View all',
              onActionTap: () => open(Routes.studyTool(allToolsKey)),
            ),
          ),
          const SizedBox(height: _gap),
          _inset(
            MaterialsToolTiles(
              counts: counts,
              onTap: (kind) => open(Routes.studyTool(kind.name)),
            ),
          ),
          if (inProgress.isNotEmpty) ...[
            const SizedBox(height: _gap),
            _inset(const SectionHeader(title: 'In Progress')),
            for (final material in inProgress) ...[
              const SizedBox(height: _gap),
              MaterialsInProgressCard(
                material: material,
                onTap: () => open(Routes.reader(material.id)),
              ),
            ],
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: _gap),
            _inset(const SectionHeader(title: 'Recently Created')),
            for (final material in recent) ...[
              const SizedBox(height: _gap),
              MaterialsRecentRow(
                material: material,
                now: now,
                onTap: () => open(materialRoute(material)),
              ),
            ],
          ],
          if (packs.isNotEmpty) ...[
            const SizedBox(height: _gap),
            _inset(
              SectionHeader(
                title: 'Downloaded for offline',
                actionLabel: 'View all',
                onActionTap: () => open(Routes.downloads),
              ),
            ),
            const SizedBox(height: _gap),
            _inset(
              MaterialsOfflineCard(
                packs: packs,
                usedBytes: usedBytes,
                onOpen: () => open(Routes.downloads),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The first [listLimit] of [materials]; none while they load or fail.
  static List<StudyMaterial> _first(List<StudyMaterial>? materials) =>
      materials == null ? const [] : materials.take(listLimit).toList();
}
