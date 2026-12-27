import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/attempt.dart';
import '../../../../data/models/comment.dart';
import '../../application/quiz_run_controller.dart';
import '../widgets/assigned_review.dart';
import '../widgets/discussion_sheet.dart';
import '../widgets/game_sound_hooks.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/question_content.dart';
import '../widgets/question_footer.dart';
import '../widgets/question_sheets.dart';
import '../widgets/quiz_run_sounds.dart';

/// Question (v2 QS1–QS3 and feedback QF3/QF4, restyling 124–126; the
/// wrong-answer sheet, 129): one question of a run at a time, from
/// `/play/run/:attemptId`.
///
/// A back bar titled "Question 1 of 20", then, scrolling, the progress (the
/// questions done), the game mode, the question type and the hearts, the
/// question and its answers, over a pinned button. Pick an option (or type
/// the answer of an identification question, GAP-16) and "Check answer"
/// (waiting until there is an answer) records it:
/// - right (QF3): the option turns Sprout, a large card says "Correct!" with
///   the answer, the explanation and the source (the 10 points of a first try
///   still count, without 125's chip), and the button reads "Next question"
///   (INC-4), or "Finish quiz" after the last one (QS3);
/// - wrong: a heart goes, and the wrong-answer sheet (129) asks for "Try
///   again" or "Reveal answer & comments", or, once the student ticked
///   "Don't ask again" (or the game settings say not to ask), the answer
///   shows at once;
/// - revealed (QF4): the pick turns Talon and the right option Sprout with an
///   empty ring, the card says "Not quite" and names the answer, and, as in
///   126 (INC-43), the class discussion shows under it (when the game
///   settings show comments). "View all" and "Add a comment" open the
///   discussion sheet (128), Reply opens it with the composer focused, Helpful
///   marks the comment on the spot, and Report opens its coming-soon page
///   (GAP-19).
///
/// That is a game ([AttemptKind.game], QS2/QS3). The two runs without hearts
/// differ: a generated quiz (QS1, QF1, QF2) says "AI-generated", checks a tap
/// at once under a waiting "Tap an answer above", and ends with "See
/// results"; mistake practice (QS4, QF5, QF6) is titled "Practice question
/// 1", says "Mistake practice" and goes on with "Continue practice". Both
/// show a wrong answer at once (no sheet, no heart, no discussion). A reader
/// quiz ("Quiz me" in the reader, RQ1–RQ3) plays as a generated quiz under
/// "Quick practice", without the pills, and its one question ends with "Back
/// to reader": that finishes the run and pops back to the reader (to Play,
/// under the run's path, after a deep link), with no results page.
///
/// An assigned quiz (AQ1–AQ4) is titled "Sample question 1 of 2", says
/// "Assigned quiz" (with the swords glyph) and shows no feedback: a tap
/// records the pick and the next question follows, under a waiting "Tap one
/// answer to continue". Back steps to the question before. After the last
/// answer the page turns into the review ([AssignedReview], AQ3, at the same
/// path): "Submit sample attempt" ends the run and replaces it with the
/// submission page (AQ4, on the results path), "Review from question 1"
/// goes over the answers again (each shows its pick), and Back returns to
/// the last question. The copy is the demo's (INC-69).
///
/// The last heart ends the run (GAP-18): a provisional sheet says so and
/// leads to the results. After the last question "Finish quiz" scores the run
/// and replaces this screen with the results (132), so Back does not return
/// into the run. Back mid-run (the bar's or the system's) asks "Leave the
/// quiz?" first (no frame draws it, GAP-33): a new start is a new run, so
/// leaving drops this one, unscored. A reader quiz, one question on the
/// page under it, leaves at once.
///
/// Loading shows a loader, a failed load an [ErrorState] whose retry loads the
/// run again, and a quiz without questions an [EmptyState] (provisional copy,
/// GAP-21). A failed save puts a notice above the button, which tries again.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key, required this.attemptId});

  final String attemptId;

  /// Labels of the pinned button.
  static const checkLabel = 'Check answer';
  static const nextLabel = 'Next question';
  static const finishLabel = 'Finish quiz';

  /// A generated quiz: the waiting button (QS1) and the last one (GQ26).
  static const tapLabel = 'Tap an answer above';
  static const seeResultsLabel = 'See results';

  /// Mistake practice, after every answer (QF5, QF6).
  static const continuePracticeLabel = 'Continue practice';

  /// An assigned quiz: the waiting button (AQ1) and the notice after a
  /// failed save.
  static const assignedTapLabel = 'Tap one answer to continue';
  static const saveFailure = "Couldn't save your answer";

  /// A reader quiz: the bar's title (RQ1) and the button after the answer
  /// (RQ2, RQ3).
  static const readerQuizTitle = 'Quick practice';
  static const backToReaderLabel = 'Back to reader';

  /// The bar's title: "Question 2 of 20", "Practice question 1" in mistake
  /// practice (QS4), or "Quick practice" in a reader quiz (RQ1).
  static String titleOf(QuizRun run) => switch (run.kind) {
    AttemptKind.game ||
    AttemptKind.generated => 'Question ${run.number} of ${run.total}',
    AttemptKind.mistakePractice => 'Practice question ${run.number}',
    AttemptKind.readerQuiz => readerQuizTitle,
    AttemptKind.assigned => 'Sample question ${run.number} of ${run.total}',
  };

  /// The button once the question is over, by the kind of run.
  static String continueLabelOf(QuizRun run) => switch (run.kind) {
    AttemptKind.game => run.isLast ? finishLabel : nextLabel,
    AttemptKind.generated => run.isLast ? seeResultsLabel : nextLabel,
    AttemptKind.mistakePractice => continuePracticeLabel,
    AttemptKind.readerQuiz => backToReaderLabel,
    // Never over with feedback: a pick goes straight on (AQ1).
    AttemptKind.assigned => nextLabel,
  };

  /// Titles of the notice over the button after a failed save.
  static const checkFailure = "Couldn't check your answer";
  static const finishFailure = "Couldn't finish the quiz";

  /// "Leave the quiz?" (GAP-33): what leaving costs, by the kind of run.
  static const leaveTitle = 'Leave the quiz?';
  static const leaveScoredBody =
      "Your answers so far won't be scored, and you won't get XP or study "
      'points for them.';
  static const leavePracticeBody = "Your answers so far won't be scored.";
  static const leaveAssignedBody = "Your sample attempt won't be submitted.";

  static String leaveBodyOf(AttemptKind kind) => switch (kind) {
    AttemptKind.game => leaveScoredBody,
    AttemptKind.assigned => leaveAssignedBody,
    AttemptKind.generated ||
    AttemptKind.mistakePractice ||
    AttemptKind.readerQuiz => leavePracticeBody,
  };

  /// Copy of the empty state (a quiz without questions). Provisional.
  static const emptyTitle = 'No questions yet';
  static const emptyMessage = 'This quiz has no questions to answer.';
  static const emptyAction = 'Go back';

  /// Space around the page (spec 124, "Frame 1147": 16).
  static const pageInset = AppSpacing.md;

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen>
    with GameSoundHooks {
  /// How long the page takes to scroll the answer's feedback into view.
  static const _revealDuration = Duration(milliseconds: 250);

  final _feedbackKey = GlobalKey();

  /// A sheet (wrong answer, out of hearts) is on screen.
  bool _sheetOpen = false;
  bool _syncQueued = false;

  /// The results are being opened, so nothing else should happen here.
  bool _left = false;

  /// "Leave the quiz?" is open.
  bool _asking = false;

  QuizRunController get _controller =>
      ref.read(quizRunControllerProvider(widget.attemptId).notifier);

  /// Opens the sheet or the results the run's state asks for, after the
  /// frame. It is asked after every build and when a sheet has closed, and
  /// looks at the run as it is then, so a missed change cannot leave a wrong
  /// answer without its sheet.
  void _queueSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncQueued = false;
      if (mounted) _sync();
    });
  }

  void _sync() {
    if (_left || _sheetOpen || _asking) return;
    final run = ref.read(quizRunControllerProvider(widget.attemptId)).value;
    if (run == null) return;
    if (run.finished != null) {
      if (run.kind == AttemptKind.readerQuiz) {
        _backToReader();
      } else {
        _openResults();
      }
    } else if (run.phase == QuizRunPhase.wrong) {
      _showSheet(
        showWrongAnswerSheet(
          context,
          attemptId: widget.attemptId,
          answer: run.answerText,
        ),
      );
    } else if (run.phase == QuizRunPhase.outOfHearts) {
      _showSheet(showOutOfHeartsSheet(context, attemptId: widget.attemptId));
    }
  }

  void _showSheet(Future<void> sheet) {
    _sheetOpen = true;
    unawaited(
      sheet.whenComplete(() {
        _sheetOpen = false;
        if (mounted) _queueSync();
      }),
    );
  }

  /// The run is scored: the results replace the question, so Back does not
  /// return into the run.
  void _openResults() {
    _left = true;
    context.pushReplacement(Routes.quizResults(widget.attemptId));
  }

  /// A finished reader quiz goes back to the reader under it (RQ2, RQ3).
  void _backToReader() {
    _left = true;
    _back();
  }

  /// The bar's Back: in an assigned quiz, the question before (or, from the
  /// review, the last); otherwise, and on question 1, the page is left,
  /// after "Leave the quiz?" while the run is on.
  void _onBack() {
    if (_controller.previous()) return;
    unawaited(_leave());
  }

  /// A run under way asks before it is left; a reader quiz, a finished run
  /// and a page without a run (loading, failed, empty) do not.
  bool _asksToLeave(QuizRun? run) =>
      !_left &&
      run != null &&
      run.hasQuestions &&
      run.finished == null &&
      run.kind != AttemptKind.readerQuiz;

  Future<void> _leave() async {
    if (_asking || _sheetOpen) return;
    final run = ref.read(quizRunControllerProvider(widget.attemptId)).value;
    if (_asksToLeave(run)) {
      _asking = true;
      final leave = await showLeaveGameSheet(
        context,
        title: QuestionScreen.leaveTitle,
        body: QuestionScreen.leaveBodyOf(run!.kind),
      );
      _asking = false;
      if (!mounted) return;
      if (!leave) {
        _queueSync();
        return;
      }
    }
    _back();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  /// After the answer is checked, scrolls the feedback card into view if it
  /// sits below the fold (long questions, small screens). Nothing moves when
  /// it is visible.
  void _revealFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _feedbackKey.currentContext;
      if (!mounted || target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: _revealDuration,
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  /// Opens the discussion sheet (128) of the question [questionId], with the
  /// composer focused for Reply. One sheet at a time: a second tap while it is
  /// opening does nothing.
  void _openDiscussion(String questionId, {bool focusComposer = false}) {
    if (_sheetOpen) return;
    _showSheet(
      showDiscussionSheet(
        context,
        questionId: questionId,
        onReport: _openReport,
        focusComposer: focusComposer,
      ),
    );
  }

  /// Report on [comment]: "Report a comment" (GAP-19).
  void _openReport(Comment comment) {
    context.push(Routes.reportComment(comment.id));
  }

  @override
  void initState() {
    super.initState();
    loadSounds(QuizRunSounds.all);
  }

  @override
  Widget build(BuildContext context) {
    final provider = quizRunControllerProvider(widget.attemptId);
    final run = ref.watch(provider);
    keepSounds();
    ref.listen(
      provider,
      (before, after) =>
          playCues(QuizRunSounds.cuesOf(before?.value, after.value)),
    );
    // Scroll the feedback into view the moment the question is over.
    ref.listen(provider.select((s) => s.value?.phase), (previous, phase) {
      final over =
          phase == QuizRunPhase.correct || phase == QuizRunPhase.revealed;
      if (over && previous != phase) _revealFeedback();
    });
    _queueSync();

    final data = run.value;
    return PopScope(
      canPop: !_asksToLeave(data),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _page(run),
    );
  }

  Widget _page(AsyncValue<QuizRun> run) {
    final data = run.value;
    if (data != null && data.phase == QuizRunPhase.review) {
      return AssignedReview(
        quizTitle: data.quiz.title,
        classCode: data.quiz.classCode,
        answered: data.answeredCount,
        total: data.total,
        onBack: _onBack,
        onSubmit: () => unawaited(_controller.submit()),
        onReviewFromStart: _controller.reviewFromStart,
        submitting: data.saving || data.finished != null,
        submitFailed: data.saveFailed,
      );
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(
              title: data != null && data.hasQuestions
                  ? QuestionScreen.titleOf(data)
                  : null,
              onBack: _onBack,
            ),
            Expanded(child: _body(run)),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncValue<QuizRun> run) {
    if (run.hasError && !run.isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(QuestionScreen.pageInset),
          child: ErrorState(
            onRetry: () =>
                ref.invalidate(quizRunControllerProvider(widget.attemptId)),
          ),
        ),
      );
    }
    if (!run.hasValue || run.isLoading) {
      return const Center(child: AppLoader());
    }
    final data = run.requireValue;
    if (!data.hasQuestions) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(QuestionScreen.pageInset),
          child: EmptyState(
            title: QuestionScreen.emptyTitle,
            message: QuestionScreen.emptyMessage,
            actionLabel: QuestionScreen.emptyAction,
            onAction: _back,
          ),
        ),
      );
    }
    return _question(data);
  }

  /// The question over its pinned button.
  Widget _question(QuizRun run) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            // A new scroll view per question starts it at the top.
            key: ValueKey(run.index),
            padding: const EdgeInsets.fromLTRB(
              QuestionScreen.pageInset,
              QuestionScreen.pageInset,
              QuestionScreen.pageInset,
              AppSpacing.none,
            ),
            child: QuestionContent(
              run: run,
              onSelect: _controller.select,
              onTyped: _controller.setTyped,
              onSubmitTyped: () => unawaited(_controller.check()),
              onOpenDiscussion: () => _openDiscussion(run.question.id),
              onReply: () =>
                  _openDiscussion(run.question.id, focusComposer: true),
              onReport: _openReport,
              feedbackKey: _feedbackKey,
            ),
          ),
        ),
        _footer(run),
      ],
    );
  }

  /// The pinned button of the state the run is in: "Check answer" while
  /// answering (waiting for an answer, and while the wrong-answer sheet or the
  /// out-of-hearts sheet has the say), and [QuestionScreen.continueLabelOf]
  /// once the question is over. In a generated quiz a tap checks, so the
  /// button only waits, "Tap an answer above" (QS1), unless that check
  /// failed: then it is "Check answer" again, to retry.
  Widget _footer(QuizRun run) {
    switch (run.phase) {
      case QuizRunPhase.answering when run.checksOnTap && !run.saveFailed:
        return QuestionFooter(
          label: run.kind.revealsAnswers
              ? QuestionScreen.tapLabel
              : QuestionScreen.assignedTapLabel,
          onPressed: null,
        );
      case QuizRunPhase.answering:
        return QuestionFooter(
          label: QuestionScreen.checkLabel,
          onPressed: run.canCheck ? () => unawaited(_controller.check()) : null,
          failure: !run.saveFailed
              ? null
              : run.kind.revealsAnswers
              ? QuestionScreen.checkFailure
              : QuestionScreen.saveFailure,
        );
      case QuizRunPhase.wrong:
      case QuizRunPhase.outOfHearts:
      // The review is a page of its own (build).
      case QuizRunPhase.review:
        return const QuestionFooter(
          label: QuestionScreen.checkLabel,
          onPressed: null,
        );
      case QuizRunPhase.correct:
      case QuizRunPhase.revealed:
        return QuestionFooter(
          label: QuestionScreen.continueLabelOf(run),
          onPressed: run.canContinue
              ? () => unawaited(_controller.next())
              : null,
          failure: run.saveFailed ? QuestionScreen.finishFailure : null,
        );
    }
  }
}
