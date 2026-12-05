import '../local/device_prefs.dart';
import '../models/offline_pack.dart';
import '../repositories/download_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/download_samples.dart';

/// In-memory [DownloadRepository]; removing a pack lowers the storage used.
///
/// The two download settings belong to this device, not to sample data:
/// they are kept in [DevicePrefs] (D-22), so they survive a restart, and
/// start from [sampleDownloadSettings]. A remote repository keeps them on
/// the device the same way. Saving still answers through [FakeConfig] first,
/// so the error scenario fails before anything is stored.
final class FakeDownloadRepository implements DownloadRepository {
  FakeDownloadRepository(this._config, {DevicePrefs? prefs})
    : _prefs = prefs ?? MemoryDevicePrefs();

  final FakeConfig _config;
  final DevicePrefs _prefs;

  final List<OfflinePack> _packs = [...sampleOfflinePacks];
  StorageUsage _usage = sampleStorageUsage;

  @override
  Future<List<OfflinePack>> fetchPacks() =>
      _config.answerList('fetchPacks', () => List.of(_packs));

  @override
  Future<StorageUsage> fetchStorageUsage() => _config.answer(
    'fetchStorageUsage',
    () => _usage,
    empty: () => StorageUsage(usedBytes: 0, totalBytes: _usage.totalBytes),
  );

  @override
  Future<DownloadSettings> fetchSettings() => _config.answer(
    'fetchSettings',
    () => DownloadSettings(
      wifiOnly:
          _prefs.getBool(PrefKeys.downloadsWifiOnly) ??
          sampleDownloadSettings.wifiOnly,
      autoDownload:
          _prefs.getBool(PrefKeys.downloadsAutoDownload) ??
          sampleDownloadSettings.autoDownload,
    ),
  );

  @override
  Future<void> saveSettings(DownloadSettings settings) async {
    await _config.answer<void>('saveSettings', () {});
    await _prefs.setBool(PrefKeys.downloadsWifiOnly, settings.wifiOnly);
    await _prefs.setBool(PrefKeys.downloadsAutoDownload, settings.autoDownload);
  }

  @override
  Future<void> removePack(String packId) =>
      _config.answer<void>('removePack', () {
        final index = _packs.indexWhere((p) => p.id == packId);
        if (index < 0) throw RepositoryException('Unknown pack "$packId"');
        final removed = _packs.removeAt(index);
        final left = _usage.usedBytes - removed.sizeBytes;
        _usage = _usage.copyWith(usedBytes: left < 0 ? 0 : left);
      });
}
