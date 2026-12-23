import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';

/// The classes the student joined: the My Classes tab (frame 93).
///
/// Auto-disposed, but Study is a shell branch that stays mounted, so the
/// provider is not released while the student is on another tab. Anything that
/// changes the list, such as joining a class, must `ref.invalidate` it.
final classesProvider = FutureProvider.autoDispose<List<StudyClass>>(
  (ref) => ref.watch(classRepositoryProvider).fetchClasses(),
);

/// One class: the banner and the stat tabs of the course overview (frame 85).
/// An unknown id fails with a `RepositoryException`.
final courseProvider = FutureProvider.autoDispose.family<StudyClass, String>(
  (ref, courseId) => ref.watch(classRepositoryProvider).fetchClass(courseId),
);

/// The class's reviewers, by week: "Weekly reviewers" on frame 85. Loaded
/// apart from [courseProvider], so the banner shows while the list loads and a
/// failing list does not hide the course.
final courseReviewersProvider = FutureProvider.autoDispose
    .family<List<StudyMaterial>, String>((ref, courseId) async {
      final reviewers = await ref
          .watch(materialRepositoryProvider)
          .fetchMaterials(classId: courseId, kind: MaterialKind.reviewer);
      return sortedByWeek(reviewers);
    });

/// [materials] with the earliest week first. Materials without a week come
/// last, and equal weeks keep their given order.
List<StudyMaterial> sortedByWeek(List<StudyMaterial> materials) {
  final indexed = [
    for (var i = 0; i < materials.length; i++)
      (index: i, material: materials[i]),
  ];
  indexed.sort((a, b) {
    final weekA = a.material.week;
    final weekB = b.material.week;
    if (weekA == weekB) return a.index.compareTo(b.index);
    if (weekA == null) return 1;
    if (weekB == null) return -1;
    return weekA.compareTo(weekB);
  });
  return [for (final entry in indexed) entry.material];
}
