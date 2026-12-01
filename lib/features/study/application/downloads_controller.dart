import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/offline_pack.dart';
import '../../../data/providers.dart';
import 'study_materials_providers.dart';

/// Where loading the two download settings stands.
enum DownloadSettingsStatus { loading, ready, failed }

/// What Downloads (90) holds besides the packs and the storage meter, which
/// are [studyPacksProvider] and [studyStorageProvider] (My Materials shows the
/// same two): the two toggles, and the removals.
final class DownloadsState {
  const DownloadsState({
    this.settingsStatus = DownloadSettingsStatus.loading,
    this.settings = const DownloadSettings(),
    this.saveFailed = false,
    this.removing = const {},
    this.removeFailed = const {},
    this.removed = const {},
  });

  /// Whether the toggles are loading, loaded or failed to load. They can be
  /// changed once they are [DownloadSettingsStatus.ready].
  final DownloadSettingsStatus settingsStatus;

  /// The toggles as shown: a change counts at once, before the repository has
  /// confirmed it, and goes back if the save fails.
  final DownloadSettings settings;

  /// The last save failed; the screen says so until it is dismissed or the
  /// next save works.
  final bool saveFailed;

  /// The ids of the packs a removal is running for.
  final Set<String> removing;

  /// The ids of the packs whose last removal failed.
  final Set<String> removeFailed;

  /// The ids of the packs that were removed during this visit.
  final Set<String> removed;

  DownloadsState copyWith({
    DownloadSettingsStatus? settingsStatus,
    DownloadSettings? settings,
    bool? saveFailed,
    Set<String>? removing,
    Set<String>? removeFailed,
    Set<String>? removed,
  }) => DownloadsState(
    settingsStatus: settingsStatus ?? this.settingsStatus,
    settings: settings ?? this.settings,
    saveFailed: saveFailed ?? this.saveFailed,
    removing: removing ?? this.removing,
    removeFailed: removeFailed ?? this.removeFailed,
    removed: removed ?? this.removed,
  );
}

/// Drives Downloads (90): the two settings toggles and the removal of packs.
/// The packs and the storage meter are not here: the screen reads
/// [studyPacksProvider] and [studyStorageProvider], which My Materials (92)
/// shares, and this controller invalidates them after a removal so both
/// screens are right.
///
/// **Settings.** They load by themselves ([DownloadsState.settingsStatus]); a
/// failed load is shown on its own, so the packs stay usable, and
/// [reloadSettings] tries again. A toggle ([setWifiOnly], [setAutoDownload])
/// shows its new position at once and is saved in the background. Saves run
/// one after another: while one is on its way, further changes are sent
/// together in the next, so two quick toggles both end up saved. A failed save
/// puts back each toggle it tried to change and sets
/// [DownloadsState.saveFailed]; a toggle changed again since stays as it is,
/// so an older failure never undoes a newer change. The notice goes away with
/// [dismissSaveFailure] or when the next save works.
///
/// **Removal.** [removePack] asks the repository to remove the pack, then
/// reloads the packs and the storage. A second call for the same pack while
/// the first runs does nothing, so a double tap removes once. A failure sets
/// [DownloadsState.removeFailed] for that pack and the removal can be tried
/// again.
///
/// The provider stays alive while a save or a removal runs, even if the screen
/// was left meanwhile, so the change is finished and the lists are reloaded;
/// answers that arrive after the provider is gone are dropped
/// (`ref.mounted`).
class DownloadsController extends Notifier<DownloadsState> {
  /// What the repository last confirmed: the loaded settings, then each saved
  /// change.
  DownloadSettings _saved = const DownloadSettings();

  /// A save loop is running.
  bool _saving = false;

  /// Counts settings loads; a load is current while its number is.
  int _loadRun = 0;

  @override
  DownloadsState build() {
    _saved = const DownloadSettings();
    _saving = false;
    // After build has returned the initial state: the load sets the state.
    scheduleMicrotask(_loadSettings);
    return const DownloadsState();
  }

  Future<void> _loadSettings() async {
    if (!ref.mounted) return;
    final run = ++_loadRun;
    DownloadSettings? settings;
    try {
      settings = await ref.read(downloadRepositoryProvider).fetchSettings();
    } on Object {
      settings = null;
    }
    // Gone meanwhile, or a newer load has started: the answer is not wanted.
    if (!ref.mounted || run != _loadRun) return;
    if (settings == null) {
      state = state.copyWith(settingsStatus: DownloadSettingsStatus.failed);
      return;
    }
    _saved = settings;
    state = state.copyWith(
      settingsStatus: DownloadSettingsStatus.ready,
      settings: settings,
    );
  }

  /// Loads the settings again ("Try again" after a failed load). Does nothing
  /// while a save runs: the settings are known then, and a late answer must
  /// not replace a change that is being saved.
  void reloadSettings() {
    if (!ref.mounted || _saving) return;
    state = state.copyWith(settingsStatus: DownloadSettingsStatus.loading);
    unawaited(_loadSettings());
  }

  /// "Try again" on the whole page: reloads the packs and the storage (the
  /// providers My Materials shares) and the settings.
  void reloadAll() {
    if (!ref.mounted) return;
    ref.invalidate(studyPacksProvider);
    ref.invalidate(studyStorageProvider);
    reloadSettings();
  }

  /// "Download on Wi-Fi only".
  void setWifiOnly(bool on) => _change(state.settings.copyWith(wifiOnly: on));

  /// "Auto-download new reviewers".
  void setAutoDownload(bool on) =>
      _change(state.settings.copyWith(autoDownload: on));

  /// Hides the failed-save notice.
  void dismissSaveFailure() {
    if (!ref.mounted || !state.saveFailed) return;
    state = state.copyWith(saveFailed: false);
  }

  void _change(DownloadSettings next) {
    if (!ref.mounted || state.settingsStatus != DownloadSettingsStatus.ready) {
      return;
    }
    state = state.copyWith(settings: next);
    unawaited(_save());
  }

  /// Saves what is shown until it is what the repository has: one save at a
  /// time, so a change made meanwhile goes out in the next one.
  Future<void> _save() async {
    if (_saving) return; // the running loop sends the new change too
    _saving = true;
    final keepAlive = ref.keepAlive();
    var failed = false;
    try {
      while (ref.mounted && !_same(state.settings, _saved)) {
        final target = state.settings;
        var saved = true;
        try {
          await ref.read(downloadRepositoryProvider).saveSettings(target);
        } on Object {
          saved = false;
        }
        if (!ref.mounted) return;
        if (saved) {
          _saved = target;
          // The notice of an earlier try goes once a save works, unless this
          // run has failed too.
          if (!failed && state.saveFailed) {
            state = state.copyWith(saveFailed: false);
          }
        } else {
          failed = true;
          state = state.copyWith(
            settings: _rolledBack(target),
            saveFailed: true,
          );
        }
      }
    } finally {
      _saving = false;
      if (ref.mounted) keepAlive.close();
    }
  }

  /// The toggles after a failed save of [target]: each one [target] changed
  /// goes back to the saved value, unless it was changed again since; that
  /// newer change is still to be saved.
  DownloadSettings _rolledBack(DownloadSettings target) {
    final shown = state.settings;
    return DownloadSettings(
      wifiOnly: target.wifiOnly == shown.wifiOnly
          ? _saved.wifiOnly
          : shown.wifiOnly,
      autoDownload: target.autoDownload == shown.autoDownload
          ? _saved.autoDownload
          : shown.autoDownload,
    );
  }

  static bool _same(DownloadSettings a, DownloadSettings b) =>
      a.wifiOnly == b.wifiOnly && a.autoDownload == b.autoDownload;

  /// Forgets the failure of the last removal of [packId], when its sheet opens
  /// again.
  void clearRemoveFailure(String packId) {
    if (!ref.mounted || !state.removeFailed.contains(packId)) return;
    state = state.copyWith(removeFailed: _without(state.removeFailed, packId));
  }

  /// Removes the downloaded pack [packId] and reloads the packs and the
  /// storage. Returns true when it was removed. Returns false when the
  /// repository failed ([DownloadsState.removeFailed]), and without asking
  /// when a removal of that pack is already running or done.
  Future<bool> removePack(String packId) async {
    final current = state;
    if (!ref.mounted ||
        current.removing.contains(packId) ||
        current.removed.contains(packId)) {
      return false;
    }
    state = current.copyWith(
      removing: {...current.removing, packId},
      removeFailed: _without(current.removeFailed, packId),
    );
    final keepAlive = ref.keepAlive();
    try {
      var ok = true;
      try {
        await ref.read(downloadRepositoryProvider).removePack(packId);
      } on Object {
        ok = false;
      }
      if (!ref.mounted) return false;
      if (ok) {
        // The lists that now differ; My Materials (92) reads the same two.
        ref.invalidate(studyPacksProvider);
        ref.invalidate(studyStorageProvider);
      }
      state = state.copyWith(
        removing: _without(state.removing, packId),
        removed: ok ? {...state.removed, packId} : null,
        removeFailed: ok ? null : {...state.removeFailed, packId},
      );
      return ok;
    } finally {
      if (ref.mounted) keepAlive.close();
    }
  }

  static Set<String> _without(Set<String> ids, String id) => {
    for (final other in ids)
      if (other != id) other,
  };
}

/// The provider of [DownloadsController]; it lives while Downloads is open and
/// while a save or a removal is still running.
final downloadsControllerProvider =
    NotifierProvider.autoDispose<DownloadsController, DownloadsState>(
      DownloadsController.new,
    );
