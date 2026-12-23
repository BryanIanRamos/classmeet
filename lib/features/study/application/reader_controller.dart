import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/reader.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';

/// What the reader (87–89) shows of one material: the material, the class it
/// belongs to, its sections and the student's highlights.
final class ReaderState {
  const ReaderState({
    required this.material,
    required this.studyClass,
    required this.sections,
    required this.highlights,
    this.highlightFailed = false,
  });

  final StudyMaterial material;

  /// The material's class, for "ITE13 · Introduction to Computing"; null for
  /// a material that is not in a class, or when the class could not be read.
  final StudyClass? studyClass;

  final List<ReaderSection> sections;
  final List<Highlight> highlights;

  /// The last highlight could not be saved.
  final bool highlightFailed;

  /// "ITE13 · Introduction to Computing", or null without a class.
  String? get classLabel => switch (studyClass) {
    final c? => '${c.code} · ${c.title}',
    null => null,
  };

  /// Share of the material read, 0 to 1 ("40% read").
  double get readFraction => material.readTotal <= 0
      ? 0
      : (material.readDone / material.readTotal).clamp(0, 1).toDouble();

  /// The highlights of the section [sectionId], in text order.
  List<Highlight> highlightsIn(String sectionId) =>
      highlights.where((h) => h.sectionId == sectionId).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  /// Whether the range [start]–[end] of [sectionId] is highlighted already.
  bool isHighlighted(String sectionId, int start, int end) => highlights.any(
    (h) => h.sectionId == sectionId && h.start <= start && h.end >= end,
  );

  ReaderState copyWith({List<Highlight>? highlights, bool? highlightFailed}) =>
      ReaderState(
        material: material,
        studyClass: studyClass,
        sections: sections,
        highlights: highlights ?? this.highlights,
        highlightFailed: highlightFailed ?? this.highlightFailed,
      );
}

/// Loads a material for the reader and saves the student's highlights.
///
/// The class is optional: a material outside a class, or a class that fails
/// to load, only drops the subtitle. A failed material, section or highlight
/// load fails the whole reader (its error state retries). Highlights are
/// added after the repository saved them; a failure sets
/// [ReaderState.highlightFailed] and changes nothing else. Answers that come
/// back after the reader closed are dropped (`ref.mounted`).
class ReaderController extends AsyncNotifier<ReaderState> {
  ReaderController(this.materialId);

  final String materialId;

  @override
  Future<ReaderState> build() async {
    final materials = ref.watch(materialRepositoryProvider);
    final reader = ref.watch(readerRepositoryProvider);
    final (material, sections, highlights) = await (
      materials.fetchMaterial(materialId),
      reader.fetchSections(materialId),
      reader.fetchHighlights(materialId),
    ).wait;
    StudyClass? studyClass;
    if (material.classId case final classId?) {
      try {
        studyClass = await ref
            .watch(classRepositoryProvider)
            .fetchClass(classId);
      } on Object {
        studyClass = null;
      }
    }
    return ReaderState(
      material: material,
      studyClass: studyClass,
      sections: sections,
      highlights: highlights,
    );
  }

  /// Highlights [text], the range [start]–[end] of the section [sectionId].
  /// A range that is highlighted already, or a call before the reader
  /// loaded, does nothing.
  Future<void> highlight({
    required String sectionId,
    required int start,
    required int end,
    required String text,
  }) async {
    final current = state.value;
    if (current == null || current.isHighlighted(sectionId, start, end)) {
      return;
    }
    try {
      final saved = await ref
          .read(readerRepositoryProvider)
          .addHighlight(
            Highlight(
              id: '',
              materialId: materialId,
              sectionId: sectionId,
              start: start,
              end: end,
              text: text,
            ),
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          highlights: [...latest.highlights, saved],
          highlightFailed: false,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(highlightFailed: true));
    }
  }

  /// Hides the "could not save" notice.
  void dismissHighlightError() {
    final current = state.value;
    if (current == null || !current.highlightFailed) return;
    state = AsyncData(current.copyWith(highlightFailed: false));
  }
}

final readerControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ReaderController, ReaderState, String>(ReaderController.new);

/// The mind map of a material, for the reader's Visual mode (88).
final readerMindMapProvider = FutureProvider.autoDispose
    .family<MindMap, String>(
      (ref, materialId) =>
          ref.watch(readerRepositoryProvider).fetchMindMap(materialId),
    );
