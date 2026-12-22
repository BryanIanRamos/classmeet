import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../data/models/material.dart';
import '../../../data/models/offline_pack.dart';
import '../../../data/providers.dart';

/// The whole study library. My Materials (92) counts it for "Browse by tool",
/// and its load decides whether the tab shows its content, a loader or an
/// error state.
final studyLibraryProvider = FutureProvider<List<StudyMaterial>>(
  (ref) => ref.watch(materialRepositoryProvider).fetchMaterials(),
);

/// One kind of the library, for its tool page: Your reviewers (CS4), Your
/// mind maps (CS8). Read again each time the page opens.
final studyToolMaterialsProvider = FutureProvider.autoDispose
    .family<List<StudyMaterial>, MaterialKind>(
      (ref, kind) =>
          ref.watch(materialRepositoryProvider).fetchMaterials(kind: kind),
    );

/// The whole library for "View all" (`/study/tool/all`). Read again each
/// time the page opens.
final studyAllMaterialsProvider =
    FutureProvider.autoDispose<List<StudyMaterial>>(
      (ref) => ref.watch(materialRepositoryProvider).fetchMaterials(),
    );

/// "In Progress" (92): started and unfinished materials.
final studyInProgressProvider = FutureProvider<List<StudyMaterial>>(
  (ref) => ref.watch(materialRepositoryProvider).fetchInProgress(),
);

/// "Recently Created" (92): newest first.
final studyRecentProvider = FutureProvider<List<StudyMaterial>>(
  (ref) => ref.watch(materialRepositoryProvider).fetchRecent(),
);

/// "Downloaded for offline" (92): the saved packs (listed in full by 90).
final studyPacksProvider = FutureProvider<List<OfflinePack>>(
  (ref) => ref.watch(downloadRepositoryProvider).fetchPacks(),
);

/// The storage the downloads use: the size in "3 items saved · 120 MB" (92).
final studyStorageProvider = FutureProvider<StorageUsage>(
  (ref) => ref.watch(downloadRepositoryProvider).fetchStorageUsage(),
);

/// Reloads everything My Materials shows. The tab calls it when the user
/// returns from a screen it opened, and on pull to refresh. Call it too from
/// whatever changes the library or the downloads (a created reviewer, a
/// removed pack):
///
/// ```dart
/// invalidateStudyMaterials(ref.invalidate);
/// ```
void invalidateStudyMaterials(
  void Function(ProviderOrFamily provider) invalidate,
) {
  invalidate(studyLibraryProvider);
  invalidate(studyInProgressProvider);
  invalidate(studyRecentProvider);
  invalidate(studyPacksProvider);
  invalidate(studyStorageProvider);
}
