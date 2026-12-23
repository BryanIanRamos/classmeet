import 'dart:io';
import 'dart:typed_data';

import 'package:classmeet/core/assets/app_images.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_assets.dart';

/// A WebP header: RIFF, the size, WEBP, then [chunk] and its payload.
Uint8List _webp(String chunk, List<int> payload) => Uint8List.fromList([
  ...'RIFF'.codeUnits,
  0,
  0,
  0,
  0,
  ...'WEBP'.codeUnits,
  ...chunk.codeUnits,
  ...payload,
  ...List.filled(32, 0),
]);

void main() {
  test('every app image is a WebP, 3x unless provisional', () {
    for (final image in AppImages.all) {
      final size = webpSize(File(image.path).readAsBytesSync());
      expect(size, isNotNull, reason: image.path);
      if (image.provisional) continue;
      expect(size, (
        (image.width * 3).round(),
        (image.height * 3).round(),
      ), reason: image.path);
    }
  });

  test('reads the extended and the lossy headers too', () {
    // VP8X: flags and reserved (4 + 4 bytes of size first), then width - 1
    // and height - 1 on 24 bits each.
    expect(
      webpSize(_webp('VP8X', [0, 0, 0, 0, 0, 0, 0, 0, 0x8F, 1, 0, 49, 0, 0])),
      (400, 50),
    );
    // VP8: size, frame tag (3), start code (3), then width and height on
    // 14 bits each.
    expect(
      webpSize(
        _webp('VP8 ', [0, 0, 0, 0, 0, 0, 0, 0x9D, 0x01, 0x2A, 64, 1, 32, 0]),
      ),
      (320, 32),
    );
    expect(webpSize(Uint8List.fromList(List.filled(40, 0))), isNull);
  });
}
