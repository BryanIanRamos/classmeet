import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// The image at [path]: an `assets/` image (the samples), or a photo on
/// this device (a written reviewer's photo, a profile picture). On the web
/// a picked photo is a blob URL.
ImageProvider localImageOf(String path) {
  if (path.startsWith('assets/')) return AssetImage(path);
  if (kIsWeb) return NetworkImage(path);
  return FileImage(File(path));
}
