import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';
import '../../study/application/classes_providers.dart';

/// A class found by its code, before joining it (CF1).
final class JoinPreview {
  const JoinPreview({
    required this.code,
    required this.studyClass,
    required this.alreadyJoined,
  });

  /// The code as typed or scanned, trimmed; joining takes it back.
  final String code;
  final StudyClass studyClass;

  /// The student is in this class already, so there is nothing to join.
  final bool alreadyJoined;
}

/// The class behind a code and whether the student is in it already, for
/// "Is this your class?" (CF1). Fails for an unknown code.
final joinPreviewProvider = FutureProvider.autoDispose
    .family<JoinPreview, String>((ref, code) async {
      final classes = ref.watch(classRepositoryProvider);
      final (found, joined) = await (
        classes.findClassByCode(code),
        classes.fetchClasses(),
      ).wait;
      return JoinPreview(
        code: code,
        studyClass: found,
        alreadyJoined: joined.any((c) => c.id == found.id),
      );
    });

/// Where "Join class" on CF1 stands: joining (both buttons wait), or failed
/// (the page says so and the button works again).
final class JoinPreviewState {
  const JoinPreviewState({this.joining = false, this.failed = false});

  final bool joining;
  final bool failed;
}

/// "Join class" on CF1 for one code: [join] joins the class, reloads My
/// Classes (93) and returns the class, or null when it failed. The provider
/// stays alive until it is done.
class JoinPreviewController extends Notifier<JoinPreviewState> {
  JoinPreviewController(this.code);

  final String code;

  @override
  JoinPreviewState build() => const JoinPreviewState();

  Future<StudyClass?> join() async {
    if (state.joining) return null;
    final keepAlive = ref.keepAlive();
    state = const JoinPreviewState(joining: true);
    try {
      final joined = await ref.read(classRepositoryProvider).joinClass(code);
      if (!ref.mounted) return null;
      ref.invalidate(classesProvider);
      state = const JoinPreviewState();
      return joined;
    } on Object {
      if (ref.mounted) state = const JoinPreviewState(failed: true);
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

final joinPreviewControllerProvider = NotifierProvider.autoDispose
    .family<JoinPreviewController, JoinPreviewState, String>(
      JoinPreviewController.new,
    );
