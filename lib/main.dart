import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_retry.dart';
import 'data/device/android_home_screen_widgets.dart';
import 'data/device/camera_code_scanner.dart';
import 'data/device/device_note_picker.dart';
import 'data/device/device_sound_player.dart';
import 'data/device/local_study_reminders.dart';
import 'data/device/tts_speech_engine.dart';
import 'data/local/shared_device_prefs.dart';
import 'data/providers.dart';
import 'features/play/presentation/widgets/boss_fight_art.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Settings and flags load before the first frame, so the router knows
  // where the last session stopped (D-22).
  final prefs = await SharedDevicePrefs.loadOrMemory();
  // The phone reads Listen aloud (10.5), takes photos of notes (10.3),
  // schedules study reminders (10.6), scans class QR codes (10.4) and plays
  // the games' sounds;
  // desktop builds have none of these, so they stay silent, choose image
  // files, schedule nothing and show the drawn viewfinder. Android also
  // keeps the "Study streak" home-screen widget up to date (13.7).
  final isPhone =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  runApp(
    ProviderScope(
      overrides: [
        devicePrefsProvider.overrideWithValue(prefs),
        if (isPhone) speechEngineProvider.overrideWithValue(TtsSpeechEngine()),
        if (isPhone) soundPlayerProvider.overrideWithValue(DeviceSoundPlayer()),
        if (isPhone)
          studyRemindersProvider.overrideWithValue(LocalStudyReminders()),
        if (isPhone)
          codeScannerProvider.overrideWithValue(const CameraCodeScanner()),
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          homeScreenWidgetsProvider.overrideWithValue(
            const AndroidHomeScreenWidgets(),
          ),
        notePickerProvider.overrideWith(
          (ref) => DeviceNotePicker(hasCamera: isPhone),
        ),
        // The animated Boss Fight characters (Rive) need its native library.
        bossFightArtProvider.overrideWith(loadBossFightArt),
      ],
      // A failed load shows its error state within a second (see appRetry).
      retry: appRetry,
      child: const ClassMeetApp(),
    ),
  );
}
