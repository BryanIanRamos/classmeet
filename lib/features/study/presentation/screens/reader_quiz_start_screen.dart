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
import '../../application/reader_quiz_start.dart';

/// "Quiz me" on a sentence of the reader, from
/// `/study/reader/:materialId/quiz-me?text=…`: starts the reader quiz and
/// hands over to its question (RQ1, `/play/run/:attemptId`), which replaces
/// this page, so "Back to reader" and Back return to the reader.
///
/// While the quiz starts, a loader under the bar "Quick practice" (RQ1's
/// title); a failed start an [ErrorState] whose retry starts again; a
/// reviewer with no question to ask yet an [EmptyState] that leads back.
/// The design has neither (provisional copy, GAP-45). Quiz me spends no
/// talons: RQ1 shows no cost (INC-68).
class ReaderQuizStartScreen extends ConsumerStatefulWidget {
  const ReaderQuizStartScreen({
    super.key,
    required this.materialId,
    required this.text,
  });

  final String materialId;

  /// The sentence picked in the reader; empty when the link has none.
  final String text;

  static const title = 'Quick practice';

  /// Copy of the empty state. Provisional (GAP-45).
  static const emptyTitle = 'No quick practice yet';
  static const emptyMessage =
      'There is no question to practise on this reviewer yet.';
  static const emptyAction = 'Back to reader';

  @override
  ConsumerState<ReaderQuizStartScreen> createState() =>
      _ReaderQuizStartScreenState();
}

class _ReaderQuizStartScreenState extends ConsumerState<ReaderQuizStartScreen> {
  /// The question is being opened: it happens once.
  bool _opened = false;

  ReaderQuizRequest get _request =>
      (materialId: widget.materialId, text: widget.text);

  /// The question replaces this page, after the frame.
  void _open(String attemptId) {
    if (_opened) return;
    _opened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pushReplacement(Routes.question(attemptId));
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.reader(widget.materialId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = ref.watch(readerQuizStartProvider(_request));
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(title: ReaderQuizStartScreen.title, onBack: _back),
            Expanded(child: _body(start)),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncValue<Attempt?> start) {
    if (start.hasError && !start.isLoading) {
      return _centered(
        ErrorState(
          onRetry: () => ref.invalidate(readerQuizStartProvider(_request)),
        ),
      );
    }
    if (start.isLoading || !start.hasValue) {
      return const Center(child: AppLoader());
    }
    final attempt = start.requireValue;
    if (attempt == null) {
      return _centered(
        EmptyState(
          title: ReaderQuizStartScreen.emptyTitle,
          message: ReaderQuizStartScreen.emptyMessage,
          actionLabel: ReaderQuizStartScreen.emptyAction,
          onAction: _back,
        ),
      );
    }
    _open(attempt.id);
    return const Center(child: AppLoader());
  }

  Widget _centered(Widget child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: child,
    ),
  );
}
