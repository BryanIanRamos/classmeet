import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'code_scanner.dart';

/// Reads QR codes with the phone's back camera (mobile_scanner: ML Kit on
/// Android, Vision on iOS).
///
/// The plugin asks for camera access the first time a preview starts. A
/// refusal, a phone without a camera or a camera error reports
/// `onUnavailable`. The preview pauses while the app is in the background
/// and stops when it leaves the tree.
final class CameraCodeScanner implements CodeScanner {
  const CameraCodeScanner();

  @override
  bool get hasCamera => true;

  @override
  Widget preview({
    required ValueChanged<String> onCode,
    required VoidCallback onUnavailable,
  }) => MobileScanner(
    onDetect: (capture) {
      for (final barcode in capture.barcodes) {
        final text = barcode.rawValue;
        if (text != null && text.trim().isNotEmpty) {
          onCode(text);
          return;
        }
      }
    },
    // The panel behind shows while the camera starts.
    placeholderBuilder: (_) => const SizedBox.expand(),
    errorBuilder: (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onUnavailable());
      return const SizedBox.expand();
    },
  );
}
