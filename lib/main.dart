import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_retry.dart';
import 'data/local/shared_device_prefs.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Settings and flags load before the first frame, so the router knows
  // where the last session stopped (D-22).
  final prefs = await SharedDevicePrefs.loadOrMemory();
  runApp(
    ProviderScope(
      overrides: [devicePrefsProvider.overrideWithValue(prefs)],
      // A failed load shows its error state within a second (see appRetry).
      retry: appRetry,
      child: const ClassMeetApp(),
    ),
  );
}
