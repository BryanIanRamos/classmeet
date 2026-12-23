// Stand-ins check: `dart run tool/check_stand_ins.dart` (exit code 1 on
// errors).
//
// Keeps docs/backend_stand_ins.md complete, so the cleanup before the
// backend finds every file that only stands in for it:
// - every .dart file under the stand-in folders is named in the list (by its
//   file name in backticks)
// - every path the list names (`lib/…`, `test/…`, `assets/…`, …) still exists
// - every bare file name the list names is a file in a stand-in folder
import 'dart:io';

const docPath = 'docs/backend_stand_ins.md';

/// Folders that hold only stand-ins.
const standInFolders = ['lib/data/fakes', 'test/data/fakes'];

void main() {
  final errors = <String>[];
  final named = RegExp(
    r'`([^`\s]+\.(?:dart|webp|riv|png|json))`',
  ).allMatches(File(docPath).readAsStringSync()).map((m) => m[1]!).toSet();

  final standInNames = <String>{};
  for (final folder in standInFolders) {
    final files = Directory(folder).listSync(recursive: true).whereType<File>();
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart')) continue;
      final name = path.split('/').last;
      standInNames.add(name);
      if (!named.contains(name) && !named.contains(path)) {
        errors.add('$path: not in $docPath');
      }
    }
  }

  for (final entry in named) {
    if (entry.contains('/')) {
      if (!File(entry).existsSync()) {
        errors.add('$entry: listed in $docPath but missing');
      }
    } else if (!standInNames.contains(entry)) {
      errors.add(
        '$entry: listed in $docPath but not in ${standInFolders.join(' or ')}'
        ' (give its full path)',
      );
    }
  }

  for (final error in errors) {
    stderr.writeln('ERROR $error');
  }
  stdout.writeln(
    '${standInNames.length} stand-in files checked: ${errors.length} errors',
  );
  exitCode = errors.isEmpty ? 0 : 1;
}
