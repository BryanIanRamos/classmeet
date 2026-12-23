import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';

/// Where starting mistake practice stands.
enum MistakePracticeStart {
  idle,

  /// A session is being started: the button waits.
  starting,

  /// Starting failed; the button tries again.
  failed,

  /// None of the due questions can be practised (they have no answers).
  nothingToPractise,
}

/// Starts mistake practice (QS4) from the Mistake Bank's "Practice due
/// mistakes" (127): a run on the due questions of the chosen class.
///
/// One start runs at a time, so a double tap starts one session. A failed
/// start, or one with nothing to practise, says so until the next start. An
/// answer that comes back after the page is gone is dropped.
class MistakePracticeStarter extends Notifier<MistakePracticeStart> {
  /// The notices a page shows after a start that led nowhere. Provisional:
  /// the design has no copy for them (GAP-44).
  static const failureTitle = "Couldn't start practice";
  static const failureMessage = 'Check your connection and try again.';
  static const nothingTitle = 'Nothing to practise yet';
  static const nothingMessage =
      'These missed questions have no answers saved to practise with.';

  @override
  MistakePracticeStart build() => MistakePracticeStart.idle;

  /// Drops a notice of the last start (another class was chosen); a start
  /// that is running stays.
  void clear() {
    if (state != MistakePracticeStart.starting) {
      state = MistakePracticeStart.idle;
    }
  }

  /// Starts practice on the due questions of [classCode] (null: every class)
  /// and returns the attempt id, or null when it failed, there is nothing to
  /// practise, or another start is running.
  Future<String?> start({String? classCode}) async {
    if (state == MistakePracticeStart.starting) return null;
    state = MistakePracticeStart.starting;
    try {
      final attempt = await ref
          .read(attemptRepositoryProvider)
          .startMistakePractice(classCode: classCode);
      if (!ref.mounted) return null;
      state = attempt == null
          ? MistakePracticeStart.nothingToPractise
          : MistakePracticeStart.idle;
      return attempt?.id;
    } on Object {
      if (ref.mounted) state = MistakePracticeStart.failed;
      return null;
    }
  }
}

final mistakePracticeStarterProvider =
    NotifierProvider.autoDispose<MistakePracticeStarter, MistakePracticeStart>(
      MistakePracticeStarter.new,
    );
