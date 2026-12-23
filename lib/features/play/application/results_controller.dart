import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/leaderboard.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';

/// Where the rows of the leaderboard (132) stand.
enum ResultsLeaderboardStatus { loading, ready, failed }

/// What the leaderboard section of the results shows: the chosen chip (Friend,
/// Class or Link) and the rows under it.
final class ResultsLeaderboardState {
  const ResultsLeaderboardState({
    required this.scope,
    this.status = ResultsLeaderboardStatus.loading,
    this.entries = const [],
  });

  /// The chosen chip.
  final LeaderboardScope scope;

  /// Whether [entries] belong to [scope] ([ResultsLeaderboardStatus.ready]),
  /// are on their way, or failed to load.
  final ResultsLeaderboardStatus status;

  /// The ranked rows of [scope], first place first, as the repository lists
  /// them.
  final List<LeaderboardEntry> entries;

  /// The current user's own row, if the rows have one.
  LeaderboardEntry? get you => entries.where((e) => e.isYou).firstOrNull;

  ResultsLeaderboardState copyWith({
    LeaderboardScope? scope,
    ResultsLeaderboardStatus? status,
    List<LeaderboardEntry>? entries,
  }) => ResultsLeaderboardState(
    scope: scope ?? this.scope,
    status: status ?? this.status,
    entries: entries ?? this.entries,
  );
}

/// Drives the leaderboard section of the results (132) for the quiz [quizId]:
/// the chips and the rows under the chosen one.
///
/// The section loads its own rows, apart from the scores, so a failing
/// leaderboard never hides them: it starts loading when the screen shows it,
/// on [initialScope]. Choosing a chip ([selectScope]) shows it at once and
/// loads its rows (the old ones go); if that fails the section alone shows an
/// error whose retry is [retry], and another chip can still be chosen. After
/// the user changed how they appear in rankings the rows are fetched again
/// ([refresh]) under the same chip, the old ones staying until the new ones
/// are in.
///
/// Only the newest request counts: a slower, older answer (two chips tapped
/// quickly), and any answer after the screen was left, are dropped
/// (`ref.mounted`).
class ResultsLeaderboardController extends Notifier<ResultsLeaderboardState> {
  ResultsLeaderboardController(this.quizId);

  final String quizId;

  /// The chip the section opens on. The design draws Friend chosen (132),
  /// under the heading "Class leaderboard" (INC-35).
  static const initialScope = LeaderboardScope.friend;

  /// The rows the results show: the top three, and the student's own row
  /// when it ranks lower ("View all" opens the rest).
  static const previewRows = 3;

  /// How many top rows to ask for; null asks for them all.
  int? get limit => previewRows;

  /// The chip the rows open on.
  LeaderboardScope get startScope => initialScope;

  /// Counts the requests; a request is current while its number is the last.
  int _request = 0;

  @override
  ResultsLeaderboardState build() {
    // After build: a load may not touch the state before the provider has
    // finished building.
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(_load(startScope, showLoader: false));
    });
    return ResultsLeaderboardState(scope: startScope);
  }

  Future<void> _load(LeaderboardScope scope, {required bool showLoader}) async {
    final request = ++_request;
    if (showLoader) {
      state = ResultsLeaderboardState(scope: scope);
    }
    List<LeaderboardEntry>? entries;
    try {
      entries = await ref
          .read(leaderboardRepositoryProvider)
          .fetchLeaderboard(quizId, scope: scope, limit: limit);
    } on Object {
      entries = null;
    }
    // Left meanwhile, or asked again: the answer is not wanted.
    if (!ref.mounted || request != _request) return;
    state = entries == null
        ? state.copyWith(scope: scope, status: ResultsLeaderboardStatus.failed)
        : state.copyWith(
            scope: scope,
            status: ResultsLeaderboardStatus.ready,
            entries: entries,
          );
  }

  /// Chooses the chip of [scope] and loads its rows. A tap on the chosen chip
  /// does nothing, unless its rows failed to load.
  Future<void> selectScope(LeaderboardScope scope) {
    if (scope == state.scope &&
        state.status != ResultsLeaderboardStatus.failed) {
      return Future<void>.value();
    }
    return _load(scope, showLoader: true);
  }

  /// Loads the rows of the chosen chip again (the section's "Try again").
  Future<void> retry() => _load(state.scope, showLoader: true);

  /// Fetches the rows of the chosen chip again without a loader: the user
  /// changed how they appear (133), and their row follows.
  Future<void> refresh() => _load(state.scope, showLoader: false);
}

final resultsLeaderboardProvider = NotifierProvider.autoDispose
    .family<ResultsLeaderboardController, ResultsLeaderboardState, String>(
      ResultsLeaderboardController.new,
    );

/// The full leaderboard behind "View all" (GAP-19): every row of a quiz,
/// opening on the chip the results had chosen.
class FullLeaderboardController extends ResultsLeaderboardController {
  FullLeaderboardController(this.args) : super(args.quizId);

  final ({String quizId, LeaderboardScope scope}) args;

  @override
  int? get limit => null;

  @override
  LeaderboardScope get startScope => args.scope;
}

final fullLeaderboardProvider = NotifierProvider.autoDispose
    .family<
      FullLeaderboardController,
      ResultsLeaderboardState,
      ({String quizId, LeaderboardScope scope})
    >(FullLeaderboardController.new);

/// What the ranking-privacy sheet (133) shows once it has loaded: the names
/// the options stand for, the choice made and where saving stands.
final class RankingPrivacyData {
  const RankingPrivacyData({
    required this.username,
    required this.nickname,
    required this.saved,
    required this.selected,
    this.saving = false,
    this.saveFailed = false,
  });

  /// "Display name": the username, shown everywhere the design shows the
  /// user's name (D-19).
  final String username;

  /// "Nickname", e.g. "Owl_4821".
  final String nickname;

  /// The choice the repository holds.
  final RankingVisibility saved;

  /// The radio chosen: [saved] until the user picks another.
  final RankingVisibility selected;

  /// The choice is being saved: the radios and the button wait.
  final bool saving;

  /// Saving failed; the same button tries again.
  final bool saveFailed;

  /// The user picked something else than what is saved.
  bool get changed => selected != saved;

  RankingPrivacyData copyWith({
    RankingVisibility? saved,
    RankingVisibility? selected,
    bool? saving,
    bool? saveFailed,
  }) => RankingPrivacyData(
    username: username,
    nickname: nickname,
    saved: saved ?? this.saved,
    selected: selected ?? this.selected,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// Drives the ranking-privacy sheet (133) opened over the results of the quiz
/// [quizId]: loads the profile and the saved choice, takes the picks and saves.
///
/// The load shows a loader, then the options, or an error state whose retry is
/// [reload]. [select] moves the radio; [save] stores it, one save at a time
/// (a second call while one runs is turned away, so a double tap saves once).
/// Saving the choice already saved does not ask the repository. A failure
/// leaves the sheet as it was with [RankingPrivacyData.saveFailed] set, and a
/// new [save] tries again. A save that went through fetches the leaderboard's
/// rows again, so the user's row follows the choice.
///
/// The save finishes even if the sheet is dragged away meanwhile (the
/// controller stays alive until it is done).
class RankingPrivacyController extends AsyncNotifier<RankingPrivacyData> {
  RankingPrivacyController(this.quizId);

  final String quizId;

  @override
  Future<RankingPrivacyData> build() async {
    final (profile, visibility) = await (
      ref.watch(profileProvider.future),
      ref.read(profileRepositoryProvider).fetchRankingVisibility(),
    ).wait;
    return RankingPrivacyData(
      username: profile.username,
      nickname: profile.nickname,
      saved: visibility,
      selected: visibility,
    );
  }

  /// Loads the profile and the saved choice again (the error state's "Try
  /// again").
  void reload() {
    ref
      ..invalidate(profileProvider)
      ..invalidateSelf();
  }

  /// Moves the radio to [visibility]. Ignored while a save runs.
  void select(RankingVisibility visibility) {
    final data = state.value;
    if (data == null || data.saving || visibility == data.selected) return;
    state = AsyncData(data.copyWith(selected: visibility, saveFailed: false));
  }

  /// "Save preference": true once the choice is saved (or was saved already),
  /// false when it failed ([RankingPrivacyData.saveFailed]) or a save is
  /// running already.
  Future<bool> save() async {
    final data = state.value;
    if (data == null || data.saving) return false;
    if (!data.changed) return true;

    final link = ref.keepAlive();
    // Busy before the first await, so a second tap in the same frame is
    // turned away.
    final working = data.copyWith(saving: true, saveFailed: false);
    state = AsyncData(working);
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveRankingVisibility(data.selected);
      if (!ref.mounted) return true;
      state = AsyncData(
        working.copyWith(saving: false, saved: working.selected),
      );
      // The rows show the user under the new choice. Only if the results are
      // still open: a closed page has nothing to refresh.
      final leaderboard = resultsLeaderboardProvider(quizId);
      if (ref.read(leaderboard.exists)) {
        unawaited(ref.read(leaderboard.notifier).refresh());
      }
      return true;
    } on Object {
      if (ref.mounted) {
        state = AsyncData(working.copyWith(saving: false, saveFailed: true));
      }
      return false;
    } finally {
      link.close();
    }
  }
}

final rankingPrivacyControllerProvider = AsyncNotifierProvider.autoDispose
    .family<RankingPrivacyController, RankingPrivacyData, String>(
      RankingPrivacyController.new,
    );
