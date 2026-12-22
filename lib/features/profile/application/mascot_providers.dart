import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/mascot.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';

/// The student's owl (D-44): their profile, the editor and their side in
/// the games. Invalidate it after a save.
final myMascotProvider = FutureProvider<Mascot>(
  (ref) => ref.watch(mascotRepositoryProvider).fetchMine(),
);

/// Someone's owl, by person id: their public profile and their side of a
/// Quiz Battle or a Semester Rush board.
final mascotOfProvider = FutureProvider.autoDispose.family<Mascot, String>(
  (ref, personId) => ref.watch(mascotRepositoryProvider).fetchFor(personId),
);

/// How the student's owl looks; the starter owl while it loads or when it
/// can't, so a game never waits on it.
final myOwlLookProvider = Provider<OwlLook>(
  (ref) => ref.watch(myMascotProvider).value?.look ?? OwlLook.starter,
);

/// How [personId]'s owl looks, or the starter owl (see [myOwlLookProvider]).
final owlLookOfProvider = Provider.autoDispose.family<OwlLook, String>(
  (ref, personId) =>
      ref.watch(mascotOfProvider(personId)).value?.look ?? OwlLook.starter,
);

/// The editor's page (D-44): the owl being dressed, what the student has
/// earned, the subjects they can pick, and a save under way or failed.
final class MascotEditorState {
  const MascotEditorState({
    required this.saved,
    required this.draft,
    required this.progress,
    required this.subjects,
    this.saving = false,
    this.failure,
  });

  /// The owl as stored.
  final Mascot saved;

  /// The owl as the student has it now.
  final Mascot draft;
  final OwlProgress progress;

  /// The titles of the student's classes, for the favourite subject.
  final List<String> subjects;
  final bool saving;

  /// What didn't save, for an alert; null when nothing failed.
  final String? failure;

  /// Whether [piece] is earned.
  bool owns(OwlPiece piece) => piece.unlock.isMetBy(progress);

  /// Whether the draft differs from what is stored.
  bool get changed {
    final (a, b) = (draft, saved);
    return a.motto.trim() != b.motto ||
        a.favouriteSubject != b.favouriteSubject ||
        !_same(a.vibes, b.vibes) ||
        !_same(a.look.pieces, b.look.pieces);
  }

  static bool _same(List<Object> a, List<Object> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((s) => s);

  MascotEditorState copyWith({
    Mascot? saved,
    Mascot? draft,
    OwlProgress? progress,
    bool? saving,
    String? Function()? failure,
  }) => MascotEditorState(
    saved: saved ?? this.saved,
    draft: draft ?? this.draft,
    progress: progress ?? this.progress,
    subjects: subjects,
    saving: saving ?? this.saving,
    failure: failure == null ? this.failure : failure(),
  );
}

/// Dresses and describes the student's owl (D-44). Changes stay in the
/// draft until [save].
class MascotEditorController extends AsyncNotifier<MascotEditorState> {
  static const saveFailed = "Your owl didn't save. Try again.";

  @override
  Future<MascotEditorState> build() async {
    final mascots = ref.watch(mascotRepositoryProvider);
    final results = await Future.wait<Object>([
      mascots.fetchMine(),
      mascots.fetchProgress(),
      ref.watch(classRepositoryProvider).fetchClasses(),
    ]);
    final mine = results[0] as Mascot;
    return MascotEditorState(
      saved: mine,
      draft: mine,
      progress: results[1] as OwlProgress,
      subjects: [for (final c in results[2] as List<StudyClass>) c.title],
    );
  }

  void _update(MascotEditorState Function(MascotEditorState) change) {
    final current = state.value;
    if (current == null || current.saving) return;
    state = AsyncData(change(current));
  }

  /// Puts [piece] on the owl; nothing for a piece not earned yet.
  void wear(OwlPiece piece) => _update((s) {
    if (!s.owns(piece)) return s;
    final look = s.draft.look;
    final next = switch (piece) {
      final OwlFeathers p => look.copyWith(feathers: p),
      final OwlAccent p => look.copyWith(accent: p),
      final OwlHat p => look.copyWith(hat: p),
      final OwlGlasses p => look.copyWith(glasses: p),
      final OwlNeckwear p => look.copyWith(neckwear: p),
      _ => look,
    };
    return s.copyWith(draft: s.draft.copyWith(look: next));
  });

  /// Picks or drops [vibe]; a fourth is not taken.
  void toggleVibe(StudyVibe vibe) => _update((s) {
    final vibes = [...s.draft.vibes];
    if (!vibes.remove(vibe)) {
      if (vibes.length >= Mascot.maxVibes) return s;
      vibes.add(vibe);
    }
    return s.copyWith(draft: s.draft.copyWith(vibes: vibes));
  });

  void setMotto(String motto) =>
      _update((s) => s.copyWith(draft: s.draft.copyWith(motto: motto)));

  /// Picks [subject], or none.
  void setSubject(String? subject) => _update(
    (s) => s.copyWith(draft: s.draft.copyWith(favouriteSubject: () => subject)),
  );

  void dismissFailure() => _update((s) => s.copyWith(failure: () => null));

  /// Saves the draft and says whether it went.
  Future<bool> save() async {
    final current = state.value;
    if (current == null || current.saving) return false;
    final busy = current.copyWith(saving: true, failure: () => null);
    state = AsyncData(busy);
    try {
      final saved = await ref
          .read(mascotRepositoryProvider)
          .saveMine(current.draft);
      ref.invalidate(myMascotProvider);
      if (!ref.mounted) return true;
      state = AsyncData(
        busy.copyWith(saved: saved, draft: saved, saving: false),
      );
      return true;
    } on Object {
      if (ref.mounted) {
        state = AsyncData(
          busy.copyWith(saving: false, failure: () => saveFailed),
        );
      }
      return false;
    }
  }
}

final mascotEditorProvider =
    AsyncNotifierProvider.autoDispose<
      MascotEditorController,
      MascotEditorState
    >(MascotEditorController.new);
