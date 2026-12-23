import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../application/assigned_quiz_start.dart';

/// Starts an assigned quiz, from `/play/assigned/:quizId` ("Start" on the
/// quiz's details, CF5, Phase 20; the dev catalog until then), and hands
/// over to its first question (AQ1, `/play/run/:attemptId`), which replaces
/// this page.
///
/// While the run starts, a loader under the bar "Assigned quiz"; a failed
/// start (an unknown quiz too) an [ErrorState] whose retry starts again.
/// The design has neither (provisional, GAP-46).
class AssignedQuizStartScreen extends ConsumerStatefulWidget {
  const AssignedQuizStartScreen({super.key, required this.quizId});

  final String quizId;

  static const title = 'Assigned quiz';

  @override
  ConsumerState<AssignedQuizStartScreen> createState() =>
      _AssignedQuizStartScreenState();
}

class _AssignedQuizStartScreenState
    extends ConsumerState<AssignedQuizStartScreen> {
  /// The question is being opened: it happens once.
  bool _opened = false;

  /// The first question replaces this page, after the frame.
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
      context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = ref.watch(assignedQuizStartProvider(widget.quizId));
    final Widget body;
    if (start.hasError && !start.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(
            onRetry: () =>
                ref.invalidate(assignedQuizStartProvider(widget.quizId)),
          ),
        ),
      );
    } else {
      if (start.hasValue && !start.isLoading) _open(start.requireValue.id);
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(title: AssignedQuizStartScreen.title, onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
