import 'package:classmeet/data/device/code_scanner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a code is read from plain text or from a link', () {
    for (final (text, code) in [
      ('  ITE16-2026 \n', 'ITE16-2026'),
      ('https://classmeet.app/join/ITE16-2026', 'ITE16-2026'),
      ('https://classmeet.app/join/ITE16-2026/', 'ITE16-2026'),
      ('https://classmeet.app/join?code=ITE16-2026', 'ITE16-2026'),
      ('classmeet://join/ITE16-2026', 'ITE16-2026'),
      ('classmeet://add?code=@carla.m', '@carla.m'),
      ('https://classmeet.app/add/@carla.m', '@carla.m'),
      ('https://classmeet.app', 'https://classmeet.app'),
      ('ITE16:2026', 'ITE16:2026'),
      ('@carla.m', '@carla.m'),
    ]) {
      expect(CodeScanner.codeIn(text), code, reason: text);
    }
  });

  test('without a camera the preview is empty', () {
    const scanner = NoCodeScanner();
    expect(scanner.hasCamera, isFalse);
    expect(
      scanner.preview(onCode: (_) {}, onUnavailable: () {}),
      isA<SizedBox>(),
    );
  });
}
