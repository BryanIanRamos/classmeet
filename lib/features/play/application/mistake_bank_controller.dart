import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/mistake.dart';
import '../../../data/providers.dart';

/// Where the list of missed questions stands once the class chip changed.
enum MistakeListStatus { loading, ready, failed }

/// What the Mistake Bank (127) shows once it has loaded: the summary card,
/// the class chips and the list under the chosen chip.
final class MistakeBankData {
  const MistakeBankData({
    required this.summary,
    required this.classCodes,
    required this.entries,
    this.classCode,
    this.listStatus = MistakeListStatus.ready,
  });

  /// The summary card ("38 questions", "12 of 38 mastered"). It counts the
  /// whole bank, whichever chip is chosen.
  final MistakeBankSummary summary;

  /// The classes that have missed questions, in the order the bank lists them
  /// first. "All" is not one of them.
  final List<String> classCodes;

  /// The chosen chip: a class code, or null for All.
  final String? classCode;

  /// The questions under the chosen chip, still to master first.
  final List<MistakeEntry> entries;

  /// Whether [entries] belong to [classCode] ([MistakeListStatus.ready]), are
  /// on their way, or failed to load.
  final MistakeListStatus listStatus;

  /// Questions still to master in the whole bank: what "Practice due
  /// mistakes" would work through.
  int get dueCount =>
      (summary.total - summary.mastered).clamp(0, summary.total);

  /// [classCode] is given as a function so a null (All) can be set; leave it
  /// out to keep the chosen chip.
  MistakeBankData copyWith({
    String? Function()? classCode,
    List<MistakeEntry>? entries,
    MistakeListStatus? listStatus,
  }) => MistakeBankData(
    summary: summary,
    classCodes: classCodes,
    classCode: classCode == null ? this.classCode : classCode(),
    entries: entries ?? this.entries,
    listStatus: listStatus ?? this.listStatus,
  );
}

/// The class codes of [entries], each once, in the order they first appear.
List<String> mistakeClassCodes(List<MistakeEntry> entries) => [
  for (final code in {for (final entry in entries) entry.classCode}) code,
];

/// Drives the Mistake Bank (127): the first load (the summary and the whole
/// list together), and the class chips, which load the list of one class.
///
/// The first load decides the page: it shows a loader, then the bank, or an
/// error state whose retry is [reload]. Choosing a chip ([selectClass]) shows
/// it at once and loads its list under it; while that runs the list shows a
/// loader, and if it fails the list alone shows an error whose retry is
/// [retryList], so the chips stay and another one can be chosen. The summary
/// and the chips are not reloaded: the summary counts the whole bank, and the
/// chips are the classes the first load found.
///
/// Only the newest request counts: a slower, older answer (two chips tapped
/// quickly), and any answer after the screen was left, are dropped
/// (`ref.mounted`).
class MistakeBankController extends AsyncNotifier<MistakeBankData> {
  /// Counts the requests after the first load; a request is current while its
  /// number is the last.
  int _request = 0;

  @override
  Future<MistakeBankData> build() => _load();

  Future<MistakeBankData> _load() async {
    final repository = ref.read(mistakeRepositoryProvider);
    final (summary, entries) = await (
      repository.fetchSummary(),
      repository.fetchMistakes(),
    ).wait;
    return MistakeBankData(
      summary: summary,
      classCodes: mistakeClassCodes(entries),
      entries: entries,
    );
  }

  /// Loads the whole page again (the error state's "Try again").
  Future<void> reload() async {
    final request = ++_request;
    state = const AsyncLoading<MistakeBankData>();
    final next = await AsyncValue.guard(_load);
    if (ref.mounted && request == _request) state = next;
  }

  /// Chooses the chip of [classCode] (null is All) and loads its list. A tap
  /// on the chosen chip does nothing, unless its list failed to load.
  Future<void> selectClass(String? classCode) async {
    final data = state.value;
    if (data == null) return;
    if (classCode == data.classCode &&
        data.listStatus != MistakeListStatus.failed) {
      return;
    }
    final request = ++_request;
    state = AsyncData(
      data.copyWith(
        classCode: () => classCode,
        listStatus: MistakeListStatus.loading,
      ),
    );
    List<MistakeEntry>? entries;
    try {
      entries = await ref
          .read(mistakeRepositoryProvider)
          .fetchMistakes(classCode: classCode);
    } on Object {
      entries = null;
    }
    // Left meanwhile, or another chip was chosen: the answer is not wanted.
    if (!ref.mounted || request != _request) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      entries == null
          ? current.copyWith(listStatus: MistakeListStatus.failed)
          : current.copyWith(
              entries: entries,
              listStatus: MistakeListStatus.ready,
            ),
    );
  }

  /// Loads the list of the chosen chip again (the list's "Try again").
  Future<void> retryList() => selectClass(state.value?.classCode);
}

final mistakeBankControllerProvider =
    AsyncNotifierProvider.autoDispose<MistakeBankController, MistakeBankData>(
      MistakeBankController.new,
    );
