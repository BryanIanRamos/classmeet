// Asset check: `dart run tool/check_assets.dart` (exit code 1 on errors).
//
// - every AppImages entry exists, is a WebP (lossless, from
//   `python tool/png_to_webp.py`), and is exactly 3x its logical size
//   (provisional entries only warn)
// - every image and icon file is registered in pubspec.yaml `flutter: assets:`
// - every file under assets/images is a WebP listed in AppImages.all
// - every AppAnimations entry exists and is registered, and every file under
//   assets/rive is listed there
// - the same for AppSound and assets/sounds
import 'dart:io';
import 'dart:typed_data';

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/assets/app_sounds.dart';

final errors = <String>[];
final warnings = <String>[];

void main() {
  final registered = _registeredAssets();

  for (final image in AppImages.all) {
    final file = File(image.path);
    if (!file.existsSync()) {
      errors.add('${image.path}: file missing');
      continue;
    }
    final size = webpSize(file.readAsBytesSync());
    if (size == null) {
      errors.add(
        '${image.path}: not a WebP (convert with tool/png_to_webp.py)',
      );
      continue;
    }
    final (w, h) = size;
    final (ew, eh) = ((image.width * 3).round(), (image.height * 3).round());
    if (w != ew || h != eh) {
      final msg =
          '${image.path}: ${w}x$h px, expected ${ew}x$eh '
          '(3x ${image.width}x${image.height})';
      (image.provisional ? warnings : errors).add(msg);
    }
    if (!_isRegistered(image.path, registered)) {
      errors.add('${image.path}: not registered in pubspec.yaml');
    }
  }

  final known = {for (final i in AppImages.all) i.path};
  for (final path in _filesUnder('assets/images')) {
    if (path.endsWith('.png')) {
      errors.add('$path: a PNG (convert with tool/png_to_webp.py)');
    } else if (!known.contains(path)) {
      errors.add('$path: not listed in AppImages.all');
    }
  }
  for (final path in _filesUnder('assets/icons')) {
    if (!_isRegistered(path, registered)) {
      errors.add('$path: not registered in pubspec.yaml');
    }
  }

  for (final path in AppAnimations.all) {
    if (!File(path).existsSync()) {
      errors.add('$path: file missing');
    } else if (!_isRegistered(path, registered)) {
      errors.add('$path: not registered in pubspec.yaml');
    }
  }
  for (final path in _filesUnder('assets/rive')) {
    if (!AppAnimations.all.contains(path)) {
      errors.add('$path: not listed in AppAnimations.all');
    }
  }

  final sounds = {for (final s in AppSound.values) s.path};
  for (final path in sounds) {
    if (!File(path).existsSync()) {
      errors.add('$path: file missing (python tool/make_sounds.py)');
    } else if (!_isRegistered(path, registered)) {
      errors.add('$path: not registered in pubspec.yaml');
    }
  }
  for (final path in _filesUnder(AppSound.folder)) {
    if (!sounds.contains(path)) {
      errors.add('$path: not listed in AppSound');
    }
  }

  for (final w in warnings) {
    stdout.writeln('WARN  $w');
  }
  for (final e in errors) {
    stdout.writeln('ERROR $e');
  }
  stdout.writeln(
    '${AppImages.all.length} images checked: '
    '${errors.length} errors, ${warnings.length} warnings',
  );
  exitCode = errors.isEmpty ? 0 : 1;
}

/// Entries of the `flutter: assets:` list in pubspec.yaml.
Set<String> _registeredAssets() {
  final result = <String>{};
  var inFlutter = false;
  var inAssets = false;
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ')) {
      inFlutter = line.startsWith('flutter:');
      inAssets = false;
    } else if (inFlutter && RegExp(r'^  \S').hasMatch(line)) {
      inAssets = line.trim() == 'assets:';
    } else if (inAssets) {
      final m = RegExp(r'^\s+-\s+(\S+)').firstMatch(line);
      if (m != null) result.add(m.group(1)!);
    }
  }
  return result;
}

/// A file is registered by its exact path or by its directory (`dir/`).
bool _isRegistered(String path, Set<String> registered) =>
    registered.contains(path) ||
    registered.contains('${path.substring(0, path.lastIndexOf('/'))}/');

List<String> _filesUnder(String dir) {
  final d = Directory(dir);
  if (!d.existsSync()) return const [];
  return [
    for (final f in d.listSync(recursive: true).whereType<File>())
      f.path.replaceAll(r'\', '/'),
  ]..sort();
}

/// Width and height of a WebP (lossy `VP8 `, lossless `VP8L` or extended
/// `VP8X`), or null if [bytes] is not one.
(int, int)? webpSize(Uint8List bytes) {
  String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
  if (bytes.length < 30 || tag(0) != 'RIFF' || tag(8) != 'WEBP') return null;
  final data = ByteData.sublistView(bytes);
  int uint24(int at) => bytes[at] | bytes[at + 1] << 8 | bytes[at + 2] << 16;
  return switch (tag(12)) {
    'VP8L' => (
      (data.getUint16(21, Endian.little) & 0x3FFF) + 1,
      ((data.getUint32(21, Endian.little) >> 14) & 0x3FFF) + 1,
    ),
    'VP8X' => (uint24(24) + 1, uint24(27) + 1),
    'VP8 ' => (
      data.getUint16(26, Endian.little) & 0x3FFF,
      data.getUint16(28, Endian.little) & 0x3FFF,
    ),
    _ => null,
  };
}
