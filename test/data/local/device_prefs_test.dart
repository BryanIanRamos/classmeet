import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/local/shared_device_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('every key is unique and in the allow list', () {
    const keys = [
      PrefKeys.sessionStatus,
      PrefKeys.downloadsWifiOnly,
      PrefKeys.downloadsAutoDownload,
      PrefKeys.gameAskBeforeReveal,
      PrefKeys.gameShowComments,
      PrefKeys.gameTimed,
      PrefKeys.listenSpeed,
      PrefKeys.a11yTextSize,
      PrefKeys.a11yReduceMotion,
      PrefKeys.a11yBoldText,
      PrefKeys.appearanceTheme,
      PrefKeys.playSeenGuides,
      PrefKeys.playSeenCards,
      PrefKeys.playSounds,
    ];
    expect(keys.toSet(), hasLength(keys.length));
    expect(PrefKeys.all, keys.toSet());
  });

  group('MemoryDevicePrefs', () {
    test('starts from its seed and forgets nothing it is told', () async {
      final prefs = MemoryDevicePrefs({PrefKeys.gameTimed: true});
      expect(prefs.getBool(PrefKeys.gameTimed), isTrue);
      expect(prefs.getString(PrefKeys.listenSpeed), isNull);

      await prefs.setString(PrefKeys.listenSpeed, 'x1_5');
      await prefs.setBool(PrefKeys.gameTimed, false);
      expect(prefs.getString(PrefKeys.listenSpeed), 'x1_5');
      expect(prefs.getBool(PrefKeys.gameTimed), isFalse);

      await prefs.remove(PrefKeys.listenSpeed);
      expect(prefs.getString(PrefKeys.listenSpeed), isNull);
      expect(prefs.values, {PrefKeys.gameTimed: false});
    });

    test('any key outside PrefKeys throws, like the real store', () {
      final prefs = MemoryDevicePrefs();
      expect(() => prefs.getBool('typo'), throwsArgumentError);
      expect(() => prefs.setString('typo', 'x'), throwsArgumentError);
      expect(() => prefs.remove('typo'), throwsArgumentError);
      expect(() => MemoryDevicePrefs({'typo': true}), throwsArgumentError);
    });

    test('a value of the wrong type reads as null', () {
      final prefs = MemoryDevicePrefs({
        PrefKeys.gameTimed: 'yes',
        PrefKeys.listenSpeed: 2,
      });
      expect(prefs.getBool(PrefKeys.gameTimed), isNull);
      expect(prefs.getString(PrefKeys.listenSpeed), isNull);
    });
  });

  group('SharedDevicePrefs', () {
    test('loads saved values and writes through to the platform', () async {
      final platform = InMemorySharedPreferencesAsync.withData({
        PrefKeys.sessionStatus: 'ready',
        'someone.else': 'not ours',
      });
      SharedPreferencesAsyncPlatform.instance = platform;

      final prefs = await SharedDevicePrefs.loadOrMemory();
      expect(prefs, isA<SharedDevicePrefs>());
      expect(prefs.getString(PrefKeys.sessionStatus), 'ready');
      // Only the app's own keys are read.
      expect(() => prefs.getString('someone.else'), throwsArgumentError);

      await prefs.setBool(PrefKeys.downloadsWifiOnly, false);
      await prefs.remove(PrefKeys.sessionStatus);

      // A second launch sees what the first one wrote.
      final next = await SharedDevicePrefs.loadOrMemory();
      expect(next.getBool(PrefKeys.downloadsWifiOnly), isFalse);
      expect(next.getString(PrefKeys.sessionStatus), isNull);
    });

    test('a value of the wrong type reads as null', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            PrefKeys.gameTimed: 'yes',
            PrefKeys.listenSpeed: true,
          });
      final prefs = await SharedDevicePrefs.loadOrMemory();
      expect(prefs.getBool(PrefKeys.gameTimed), isNull);
      expect(prefs.getString(PrefKeys.listenSpeed), isNull);
    });
  });
}
