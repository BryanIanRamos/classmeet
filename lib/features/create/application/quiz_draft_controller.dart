import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/material.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';

/// What making a quiz with AI costs (114 "Estimated cost", 116 "Total cost").
final int quizTalonCost = CreateTool.quizzes.talonCost!;

/// A reviewer a quiz can be made from (114), with the class it belongs to.
final class QuizSource {
  const QuizSource({required this.material, this.studyClass});

  final StudyMaterial material;

  /// Null for a material outside a class, or when the class did not load.
  final StudyClass? studyClass;

  String get id => material.id;

  /// "Week 1: Computer Basics".
  String get title => material.weekTitle;

  /// "ITE13 · Introduction to Computing" (117); empty without a class.
  String get classLine =>
      studyClass == null ? '' : '${studyClass!.code} · ${studyClass!.title}';

  /// The quiz title 115 starts with: "Week 1: Computer Basics Quiz".
  String get quizTitle => '$title Quiz';
}

/// The reviewers to choose from in step 1 (114): the weekly ones first, in
/// class and week order, then the others. A class that fails to load only
/// drops its line; failing materials fail the step.
final quizSourcesProvider = FutureProvider.autoDispose<List<QuizSource>>((
  ref,
) async {
  final materials = ref.watch(materialRepositoryProvider);
  final classes = ref.watch(classRepositoryProvider);
  final reviewers = await materials.fetchMaterials(kind: MaterialKind.reviewer);
  Map<String, StudyClass> byId;
  try {
    byId = {for (final c in await classes.fetchClasses()) c.id: c};
  } on Object {
    byId = const {};
  }
  return [
    for (final m in sortedSources(reviewers, byId.keys.toList()))
      QuizSource(material: m, studyClass: byId[m.classId]),
  ];
});

/// [reviewers] with a week, by the class order of [classIds] and then by week;
/// the ones without a week keep their order at the end.
List<StudyMaterial> sortedSources(
  List<StudyMaterial> reviewers,
  List<String> classIds,
) {
  int classRank(StudyMaterial m) {
    final rank = classIds.indexOf(m.classId ?? '');
    return rank < 0 ? classIds.length : rank;
  }

  final weekly = [
    for (final (index, m) in reviewers.indexed)
      if (m.week != null) (index: index, material: m),
  ];
  weekly.sort((a, b) {
    final byClass = classRank(a.material).compareTo(classRank(b.material));
    if (byClass != 0) return byClass;
    final byWeek = a.material.week!.compareTo(b.material.week!);
    return byWeek != 0 ? byWeek : a.index.compareTo(b.index);
  });
  return [
    for (final entry in weekly) entry.material,
    for (final m in reviewers)
      if (m.week == null) m,
  ];
}

/// What the student has chosen so far in the quiz wizard (114-116).
final class QuizDraft {
  const QuizDraft({this.setup = const QuizSetup(), this.titleEdited = false});

  /// The choices. Its source and title are the student's own: null and empty
  /// until they picked or typed one ([QuizDraft.resolve] fills them in).
  final QuizSetup setup;

  /// The student changed the title; picking another source keeps it then.
  final bool titleEdited;

  /// The chosen source among [sources]: the one picked, else the first. Null
  /// while there are none.
  QuizSource? sourceIn(List<QuizSource> sources) {
    for (final s in sources) {
      if (s.id == setup.sourceMaterialId) return s;
    }
    return sources.firstOrNull;
  }

  /// The title for a quiz from [source]: the student's own, or the source's
  /// when there is none or it is blank.
  String titleFor(QuizSource? source) {
    final own = setup.title.trim();
    if (titleEdited && own.isNotEmpty) return own;
    return source?.quizTitle ?? own;
  }

  /// The setup to generate from [source], with the source and title filled in.
  QuizSetup resolve(QuizSource source) =>
      setup.copyWith(sourceMaterialId: source.id, title: titleFor(source));

  QuizDraft copyWith({QuizSetup? setup, bool? titleEdited}) => QuizDraft(
    setup: setup ?? this.setup,
    titleEdited: titleEdited ?? this.titleEdited,
  );
}

/// The quiz wizard's choices (114 source, 115 customize, 116 preview).
///
/// Auto-disposed: the steps are pushed on top of each other and each watches
/// it, so it lives until the wizard is left, and a new wizard starts fresh.
class QuizDraftController extends Notifier<QuizDraft> {
  @override
  QuizDraft build() => const QuizDraft();

  void _set(QuizSetup setup) => state = state.copyWith(setup: setup);

  void selectSource(String materialId) =>
      _set(state.setup.copyWith(sourceMaterialId: materialId));

  /// The title as typed. From now on the source no longer sets it.
  void setTitle(String title) => state = QuizDraft(
    setup: state.setup.copyWith(title: title),
    titleEdited: true,
  );

  void setQuestionCount(int count) =>
      _set(state.setup.copyWith(questionCount: count));

  void setDifficulty(Difficulty difficulty) =>
      _set(state.setup.copyWith(difficulty: difficulty));

  /// Adds or removes [type]. The last one stays: a quiz needs a type.
  void toggleType(QuestionType type) {
    final types = {...state.setup.questionTypes};
    if (!types.remove(type)) {
      types.add(type);
    } else if (types.isEmpty) {
      return;
    }
    _set(state.setup.copyWith(questionTypes: types));
  }

  void setShowExplanations(bool on) =>
      _set(state.setup.copyWith(showExplanations: on));

  void setShuffle(bool on) => _set(state.setup.copyWith(shuffle: on));
}

final quizDraftProvider =
    NotifierProvider.autoDispose<QuizDraftController, QuizDraft>(
      QuizDraftController.new,
    );
