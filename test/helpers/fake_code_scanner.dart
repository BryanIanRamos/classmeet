import 'package:classmeet/data/device/code_scanner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The key of [FakeCodeScanner]'s preview.
const fakePreviewKey = ValueKey('camera preview');

/// [FakeCodeScanner]'s preview, offstage pages included.
final fakePreview = find.byKey(fakePreviewKey, skipOffstage: false);

/// A camera that reads whatever the test says it saw ([read]) and fails
/// when told to ([fail]), through the last preview built.
class FakeCodeScanner implements CodeScanner {
  ValueChanged<String>? _onCode;
  VoidCallback? _onUnavailable;

  @override
  bool get hasCamera => true;

  @override
  Widget preview({
    required ValueChanged<String> onCode,
    required VoidCallback onUnavailable,
  }) {
    _onCode = onCode;
    _onUnavailable = onUnavailable;
    return const SizedBox.expand(key: fakePreviewKey);
  }

  void read(String text) => _onCode!(text);

  void fail() => _onUnavailable!();
}
