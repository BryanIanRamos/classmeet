import 'package:flutter/widgets.dart' show IconData;

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../data/models/material.dart';

/// Copy and lookups shared by the My Materials widgets (frame 92), so the same
/// data reads the same everywhere.

/// The tool key of "View all" under "Browse by tool": every kind
/// (`/study/tool/all`, GAP-12).
const allToolsKey = 'all';

/// "11 reviewers", "8 quizzes", "5 sets", "6 maps": the count under a tool
/// tile (spec 92). One of a kind reads in the singular, none as "0 sets".
String toolCountLabel(MaterialKind kind, int count) => switch (kind) {
  MaterialKind.reviewer => countNoun(count, 'reviewer'),
  MaterialKind.quiz => countNoun(count, 'quiz', 'quizzes'),
  MaterialKind.flashcards => countNoun(count, 'set'),
  MaterialKind.mindMap => countNoun(count, 'map'),
};

/// The icon of a tool tile: book-open, clipboard-check, layers and network
/// (spec 92, "Browse by tool").
IconData toolIcon(MaterialKind kind) => switch (kind) {
  MaterialKind.reviewer => AppIcons.bookOpen,
  MaterialKind.quiz => AppIcons.clipboardCheck,
  MaterialKind.flashcards => AppIcons.layers,
  MaterialKind.mindMap => AppIcons.network,
};

/// The icon of one material in a list: a document for a reviewer and for a
/// quiz (92 draws "Networking Quiz Reviewer" with file-text, so the quiz tile's
/// clipboard stays on the tiles), layers for flashcards, network for a mind
/// map.
IconData materialIcon(MaterialKind kind) => switch (kind) {
  MaterialKind.reviewer || MaterialKind.quiz => AppIcons.fileText,
  MaterialKind.flashcards => AppIcons.layers,
  MaterialKind.mindMap => AppIcons.network,
};

/// Where a tap on [material] goes. Reviewers open in the reader, mind maps
/// in its Visual tab, and flashcards as their deck (CS6). A quiz opens the
/// Quizzes tool ("Your quizzes", CS5).
String materialRoute(StudyMaterial material) => switch (material.kind) {
  MaterialKind.reviewer => Routes.reader(material.id),
  MaterialKind.mindMap => Routes.reader(material.id, tab: 'visual'),
  MaterialKind.flashcards => Routes.flashcards(material.id),
  MaterialKind.quiz => Routes.studyTool(material.kind.name),
};

/// "Created today", "Created yesterday" or "Created 3 days ago", counted in
/// calendar days from [now] (the time of day is ignored; UTC dates, so a
/// daylight-saving change cannot shift the count). A date in the future reads
/// "Created today".
String createdLabel(DateTime createdAt, DateTime now) {
  final today = DateTime.utc(now.year, now.month, now.day);
  final created = DateTime.utc(createdAt.year, createdAt.month, createdAt.day);
  final days = today.difference(created).inDays;
  if (days <= 0) return 'Created today';
  if (days == 1) return 'Created yesterday';
  return 'Created $days days ago';
}

const _bytesPerStep = 1024;
const _sizeUnits = ['B', 'KB', 'MB', 'GB'];

/// A file size as the design writes it: "12 MB", with one decimal only when it
/// is not a whole number ("1.5 MB"), in B, KB, MB or GB (1024 steps).
String sizeLabel(int bytes) {
  var value = (bytes < 0 ? 0 : bytes).toDouble();
  var unit = 0;
  while (value >= _bytesPerStep && unit < _sizeUnits.length - 1) {
    value /= _bytesPerStep;
    unit++;
  }
  return '${_number(value, unit)} ${_sizeUnits[unit]}';
}

/// [value] to one decimal, without a trailing ".0"; whole bytes for the
/// smallest unit.
String _number(double value, int unit) {
  if (unit == 0) return value.round().toString();
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.round().toString()
      : rounded.toStringAsFixed(1);
}
