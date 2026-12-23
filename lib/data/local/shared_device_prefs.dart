import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_prefs.dart';

/// [DevicePrefs] on shared_preferences (D-22): Android's preferences on the
/// phone, a JSON file in the app's support folder on Linux.
///
/// Only `main` creates it ([loadOrMemory]); features see the interface
/// through `devicePrefsProvider`. Only the [PrefKeys] are loaded; any other
/// key throws an [ArgumentError] (shared_preferences' allow list).
/// A value of the wrong type (an older build's) reads as null, so the app
/// falls back to its default.
final class SharedDevicePrefs implements DevicePrefs {
  SharedDevicePrefs._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  /// Loads every [PrefKeys] value. If the platform store cannot be opened,
  /// the app still starts, on a [MemoryDevicePrefs] that forgets on exit.
  static Future<DevicePrefs> loadOrMemory() async {
    try {
      return SharedDevicePrefs._(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: PrefKeys.all,
          ),
        ),
      );
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'classmeet',
          context: ErrorDescription('while opening the device preferences'),
        ),
      );
      return MemoryDevicePrefs();
    }
  }

  @override
  bool? getBool(String key) => switch (_prefs.get(key)) {
    final bool value => value,
    _ => null,
  };

  @override
  String? getString(String key) => switch (_prefs.get(key)) {
    final String value => value,
    _ => null,
  };

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}
