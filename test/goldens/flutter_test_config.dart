import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_fonts.dart';

/// Runs before every golden test: loads the real fonts so goldens show
/// Plus Jakarta Sans, Inter and the Lucide icons, and points golden lookups
/// at this OS's own set (see [_PerOsGoldens]).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadAppFonts();
  final comparator = goldenFileComparator;
  if (comparator is LocalFileComparator) {
    goldenFileComparator = _PerOsGoldens(comparator);
  }
  await testMain();
}

/// Keeps one golden set per OS, in `test/goldens/<os>/` (`windows`, `linux`).
///
/// Windows and Linux anti-alias text and icons slightly differently, so an
/// image made on one OS fails on the other. Each machine compares against,
/// and `--update-goldens` writes, only its own folder. After a golden change,
/// run `flutter test --update-goldens test/goldens` on both machines and
/// commit both folders.
final class _PerOsGoldens extends GoldenFileComparator {
  _PerOsGoldens(this._local);

  final LocalFileComparator _local;

  static final _os = Platform.operatingSystem;

  @override
  Uri getTestUri(Uri key, int? version) =>
      _local.getTestUri(Uri.parse('$_os/${key.path}'), version);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    try {
      return await _local.compare(imageBytes, golden);
    } on TestFailure {
      // LocalFileComparator fails this way only when the image is missing;
      // a pixel mismatch throws a FlutterError and passes through unchanged.
      fail(
        'No $_os golden "$golden" yet. Goldens are kept per OS: run '
        '`flutter test --update-goldens test/goldens` on $_os and commit '
        'test/goldens/$_os/.',
      );
    }
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) =>
      _local.update(golden, imageBytes);
}
