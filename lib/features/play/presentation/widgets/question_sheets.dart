import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/layout/app_sheet.dart';
import '../../application/quiz_run_controller.dart';
import 'question_out_of_hearts_sheet.dart';
import 'wrong_answer_sheet.dart';

/// Opens the wrong-answer sheet (frame 129) over the question of the run
/// [attemptId] and completes when it is gone. [answer] is what the student
/// picked, shown under "YOUR ANSWER".
///
/// The sheet is a choice the student has to make: no scrim tap, drag or back
/// key closes it. "Try again" and "Reveal answer & comments" run on the run's
/// controller, and the sheet closes itself when the question leaves
/// [QuizRunPhase.wrong]; a reveal that fails to save leaves it open with a
/// notice, and the same button tries again.
Future<void> showWrongAnswerSheet(
  BuildContext context, {
  required String attemptId,
  required String answer,
}) {
  return showAppSheet<void>(
    context,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _WrongAnswerHost(attemptId: attemptId, answer: answer),
  );
}

/// Opens the out-of-hearts sheet (GAP-18) over the run [attemptId] and
/// completes when it is gone. Like the wrong-answer sheet it only closes
/// itself: "See results" ends the run and the sheet leaves with it.
Future<void> showOutOfHeartsSheet(
  BuildContext context, {
  required String attemptId,
}) {
  return showAppSheet<void>(
    context,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _OutOfHeartsHost(attemptId: attemptId),
  );
}

/// Closes the sheet this [context] belongs to, once. A sheet already on its
/// way out is not the current route any more, and a second pop would take the
/// screen under it.
void _closeSheet(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route != null && route.isCurrent) Navigator.pop(context);
}

/// Wires [WrongAnswerSheet] to the run: its buttons call the controller, its
/// waiting and failure notice follow the run, and it leaves when the question
/// does. The back key does nothing.
class _WrongAnswerHost extends ConsumerWidget {
  const _WrongAnswerHost({required this.attemptId, required this.answer});

  final String attemptId;
  final String answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = quizRunControllerProvider(attemptId);
    final controller = ref.read(provider.notifier);
    final (:busy, :failed) = ref.watch(
      provider.select(
        (s) => (
          busy: s.value?.saving ?? false,
          failed: s.value?.saveFailed ?? false,
        ),
      ),
    );
    ref.listen(provider.select((s) => s.value?.phase), (_, phase) {
      if (phase != QuizRunPhase.wrong) _closeSheet(context);
    });
    return PopScope(
      canPop: false,
      child: WrongAnswerSheet(
        answer: answer,
        busy: busy,
        failed: failed,
        onTryAgain: (dontAskAgain) {
          // Before the retry, which keeps the setting it finds.
          if (dontAskAgain) controller.setAskBeforeReveal(false);
          controller.tryAgain();
        },
        onReveal: (dontAskAgain) =>
            unawaited(controller.reveal(dontAskAgain: dontAskAgain)),
      ),
    );
  }
}

/// Wires [OutOfHeartsSheet] to the run: "See results" ends it, and the sheet
/// leaves once the run is scored. The back key does nothing.
class _OutOfHeartsHost extends ConsumerWidget {
  const _OutOfHeartsHost({required this.attemptId});

  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = quizRunControllerProvider(attemptId);
    final controller = ref.read(provider.notifier);
    final (:busy, :failed) = ref.watch(
      provider.select(
        (s) => (
          busy: s.value?.saving ?? false,
          failed: s.value?.saveFailed ?? false,
        ),
      ),
    );
    ref.listen(provider.select((s) => s.value?.finished != null), (_, done) {
      if (done) _closeSheet(context);
    });
    return PopScope(
      canPop: false,
      child: OutOfHeartsSheet(
        busy: busy,
        failed: failed,
        onContinue: () => unawaited(controller.finish()),
      ),
    );
  }
}
