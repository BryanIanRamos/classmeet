import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_retry.dart';
import 'data/device/tts_speech_engine.dart';
import 'data/local/shared_device_prefs.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Settings and flags load before the first frame, so the router knows
  // where the last session stopped (D-22).
  final prefs = await SharedDevicePrefs.loadOrMemory();
  // Listen reads aloud with the phone's voice (10.5); desktop builds have
  // no text-to-speech plugin and stay silent.
  final hasVoice =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  runApp(
    ProviderScope(
      overrides: [
        devicePrefsProvider.overrideWithValue(prefs),
        if (hasVoice) speechEngineProvider.overrideWithValue(TtsSpeechEngine()),
      ],
      // A failed load shows its error state within a second (see appRetry).
      retry: appRetry,
      child: const ClassMeetApp(),
    ),
  );
}
