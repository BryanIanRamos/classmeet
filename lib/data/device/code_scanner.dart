import 'package:flutter/widgets.dart';

/// The camera that reads QR codes for Scan class QR (CS1, task 10.4).
///
/// The app uses `CameraCodeScanner` on Android and iOS (set in `main`);
/// tests, renders, desktop builds and the dev catalog keep [NoCodeScanner],
/// so the page shows its drawn viewfinder and a `?code=` link stands in for
/// a scan.
abstract interface class CodeScanner {
  /// Whether this device scans at all: false keeps the drawn viewfinder.
  bool get hasCamera;

  /// The live camera preview, filling its box. The text of each code it
  /// reads goes to [onCode], again and again while the code stays in view;
  /// [onUnavailable] says the camera could not start (access refused, no
  /// camera, a camera error), after the frame in which that showed.
  Widget preview({
    required ValueChanged<String> onCode,
    required VoidCallback onUnavailable,
  });
}

/// No camera: the page keeps its drawn viewfinder.
final class NoCodeScanner implements CodeScanner {
  const NoCodeScanner();

  @override
  bool get hasCamera => false;

  @override
  Widget preview({
    required ValueChanged<String> onCode,
    required VoidCallback onUnavailable,
  }) => const SizedBox.shrink();
}
