import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_retry.dart';
import 'data/device/device_note_picker.dart';
import 'data/device/tts_speech_engine.dart';
import 'data/local/shared_device_prefs.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Settings and flags load before the first frame, so the router knows
  // where the last session stopped (D-22).
  final prefs = await SharedDevicePrefs.loadOrMemory();
  // The phone reads Listen aloud (10.5) and takes photos of notes (10.3);
  // desktop builds have neither, so they stay silent and choose image files.
  final isPhone =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  runApp(
    ProviderScope(
      overrides: [
        devicePrefsProvider.overrideWithValue(prefs),
        if (isPhone) speechEngineProvider.overrideWithValue(TtsSpeechEngine()),
        notePickerProvider.overrideWith(
          (ref) => DeviceNotePicker(hasCamera: isPhone),
        ),
      ],
      // A failed load shows its error state within a second (see appRetry).
      retry: appRetry,
      child: const ClassMeetApp(),
    ),
  );
}
