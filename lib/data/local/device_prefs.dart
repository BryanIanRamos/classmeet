import 'package:flutter/foundation.dart';

/// Small values kept on this device (D-22): settings and flags, never
/// account data or sample content.
///
/// Reads are synchronous: the real store (`SharedDevicePrefs`) loads every
/// key once, in `main`, before the app starts. Writes return when the
/// value is stored. Screens never use it directly; their controllers read
/// it through `devicePrefsProvider` (`lib/data/providers.dart`), whose
/// default is [MemoryDevicePrefs], so tests and renders start clean and
/// never touch the disk.
///
/// Only [PrefKeys] may be used; any other key throws an [ArgumentError].
abstract interface class DevicePrefs {
  bool? getBool(String key);
  String? getString(String key);
  Future<void> setBool(String key, bool value);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

/// Runs [write], a save whose failure costs only the value the next launch
/// would have read: the error is reported ([FlutterError.reportError]) and
/// not thrown, so what the user is doing goes on.
Future<void> writeOrReport(
  Future<void> Function() write, {
  required String what,
}) async {
  try {
    await write();
  } on Object catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'classmeet',
        context: ErrorDescription('while saving $what'),
      ),
    );
  }
}

/// Every key the app stores, so two features never share one by accident.
/// The real store loads only these (its allow list).
abstract final class PrefKeys {
  /// The name of the last `SessionStatus` (signedOut, onboarding, ready).
  static const sessionStatus = 'session.status';

  /// Downloads (90).
  static const downloadsWifiOnly = 'downloads.wifiOnly';
  static const downloadsAutoDownload = 'downloads.autoDownload';

  /// Quiz setup (123): the last game settings.
  static const gameAskBeforeReveal = 'game.askBeforeReveal';
  static const gameShowComments = 'game.showComments';
  static const gameTimed = 'game.timed';

  /// Listen (6.8): the last playback speed, by name.
  static const listenSpeed = 'listen.speed';

  /// Settings → Accessibility (GAP-74): the text size by name, reduced
  /// motion and bold text.
  static const a11yTextSize = 'a11y.textSize';
  static const a11yReduceMotion = 'a11y.reduceMotion';
  static const a11yBoldText = 'a11y.boldText';

  /// Settings → Accessibility → Theme (D-53): system, light or dark, by
  /// name.
  static const appearanceTheme = 'appearance.theme';

  /// Games (D-47): the how-to-play guides and the power-up cards this
  /// device has shown in full, as comma-separated names.
  static const playSeenGuides = 'play.seenGuides';
  static const playSeenCards = 'play.seenCards';

  /// Whether the games play sound effects.
  static const playSounds = 'play.sounds';

  static const all = {
    sessionStatus,
    downloadsWifiOnly,
    downloadsAutoDownload,
    gameAskBeforeReveal,
    gameShowComments,
    gameTimed,
    listenSpeed,
    a11yTextSize,
    a11yReduceMotion,
    a11yBoldText,
    appearanceTheme,
    playSeenGuides,
    playSeenCards,
    playSounds,
  };
}

/// Kept in memory only, for tests, renders and the default provider.
///
/// Like the real store, it takes only [PrefKeys]: any other key throws an
/// [ArgumentError], so a mistyped key fails in tests rather than quietly
/// never being saved.
final class MemoryDevicePrefs implements DevicePrefs {
  MemoryDevicePrefs([Map<String, Object> values = const {}])
    : _values = Map.of(values) {
    _values.keys.forEach(_check);
  }

  final Map<String, Object> _values;

  /// What is stored now, for tests.
  Map<String, Object> get values => Map.unmodifiable(_values);

  static void _check(String key) {
    if (!PrefKeys.all.contains(key)) {
      throw ArgumentError.value(key, 'key', 'not one of PrefKeys.all');
    }
  }

  Object? _read(String key) {
    _check(key);
    return _values[key];
  }

  @override
  bool? getBool(String key) => switch (_read(key)) {
    final bool value => value,
    _ => null,
  };

  @override
  String? getString(String key) => switch (_read(key)) {
    final String value => value,
    _ => null,
  };

  @override
  Future<void> setBool(String key, bool value) async {
    _check(key);
    _values[key] = value;
  }

  @override
  Future<void> setString(String key, String value) async {
    _check(key);
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _check(key);
    _values.remove(key);
  }
}
