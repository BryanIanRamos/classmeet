import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/mistake.dart';
import '../../application/mistake_bank_controller.dart';
import '../../application/mistake_practice_starter.dart';
import '../widgets/mistake_class_filter.dart';
import '../widgets/mistake_row.dart';
import '../widgets/mistake_summary_card.dart';

/// Mistake Bank (frame 127, `/play/mistakes`): a back bar, the summary card,
/// the class chips, a row per missed question and "Practice due mistakes"
/// pinned under the list, in a column with 16 around it and between its
/// parts.
///
/// The summary and the whole list load together ([MistakeBankController]): a
/// loader while they do, an [ErrorState] with a retry if they fail. The chips
/// come from the classes in the bank; choosing one loads that class's list
/// under the chips (a loader in the list's place, or an error with its own
/// retry), and the summary keeps counting the whole bank. The list shows the
/// questions still to master first and the mastered ones after them. An empty
/// bank shows an [EmptyState] under the bar, with no summary, chips or
/// button; a chip with no questions shows one in the list's place. The empty
/// and error copy is provisional (GAP-21).
///
/// "Practice due mistakes" starts mistake practice (QS4) on the due
/// questions of the chosen class ([MistakePracticeStarter]) and opens the run
/// over the bank; the run's answers change the bank, which loads again when
/// the run ends. The button waits for a question to master (with every
/// question mastered it is disabled) and while a session starts; a failed
/// start, or due questions without answers to practise with, show a notice
/// over it (provisional copy, GAP-44), which a chip change clears. A row
/// opens a coming-soon page ([Routes.mistakeQuestion], [rowGapId]): no
/// page for a single missed question is designed.
///
/// Back pops, or goes to the Play tab when nothing is under the screen (a deep
/// link).
class MistakeBankScreen extends ConsumerWidget {
  const MistakeBankScreen({super.key});

  static const title = 'Mistake Bank';

  /// Space around the page and between its parts (spec 127, "Frame 1147":
  /// padding 16, gap 16).
  static const gap = AppSpacing.md;

  /// Padding of the button's frame (spec 127, "Frame 17": 12).
  static const inset = AppSpacing.sm;

  /// Copy. The empty-state texts are provisional (GAP-21).
  static const practiceLabel = 'Practice due mistakes';
  static const emptyTitle = 'No missed questions yet';
  static const emptyMessage =
      'Questions you miss in a quiz will be saved here.';

  /// "No missed questions in ITE13".
  static String classEmptyTitle(String classCode) =>
      'No missed questions in $classCode';

  /// Title of the coming-soon page a row opens.
  static const rowComingSoonTitle = 'Missed question';

  /// Items that come before the rows: the summary card and the chips.
  static const _leadingItems = 2;

  /// The gap-register id the rows' coming-soon page carries: no page for a
  /// single missed question is designed (GAP-32).
  static const rowGapId = 'GAP-32';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  /// Starts practice on the due questions of [classCode] and opens the run.
  Future<void> _practice(
    BuildContext context,
    WidgetRef ref,
    String? classCode,
  ) async {
    final attemptId = await ref
        .read(mistakePracticeStarterProvider.notifier)
        .start(classCode: classCode);
    if (attemptId == null || !context.mounted) return;
    unawaited(context.push<void>(Routes.question(attemptId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(mistakeBankControllerProvider);
    final controller = ref.read(mistakeBankControllerProvider.notifier);
    final start = ref.watch(mistakePracticeStarterProvider);
    // A notice about the last start belongs to the class it was for.
    ref.listen(
      mistakeBankControllerProvider.select((s) => s.value?.classCode),
      (_, _) => ref.read(mistakePracticeStarterProvider.notifier).clear(),
    );

    final Widget body;
    if (bank.hasValue) {
      final data = bank.requireValue;
      body = _Bank(
        data: data,
        controller: controller,
        start: start,
        onPractice: () => _practice(context, ref, data.classCode),
        onOpenEntry: (entry) =>
            context.push(Routes.mistakeQuestion(entry.questionId)),
      );
    } else if (bank.hasError && !bank.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(onRetry: controller.reload),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// The page once it has loaded: the scrolling summary, chips and list, and the
/// button under them, which clears the system navigation bar.
class _Bank extends StatelessWidget {
  const _Bank({
    required this.data,
    required this.controller,
    required this.start,
    required this.onPractice,
    required this.onOpenEntry,
  });

  final MistakeBankData data;
  final MistakeBankController controller;
  final MistakePracticeStart start;
  final VoidCallback onPractice;
  final ValueChanged<MistakeEntry> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    const gap = MistakeBankScreen.gap;
    const inset = MistakeBankScreen.inset;
    if (data.classCodes.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(gap),
          child: EmptyState(
            title: MistakeBankScreen.emptyTitle,
            message: MistakeBankScreen.emptyMessage,
          ),
        ),
      );
    }
    final showRows =
        data.listStatus == MistakeListStatus.ready && data.entries.isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(gap),
            // The summary, the chips, then the rows, or the one message that
            // stands in for them.
            itemCount:
                MistakeBankScreen._leadingItems +
                (showRows ? data.entries.length : 1),
            separatorBuilder: (_, _) => const SizedBox(height: gap),
            itemBuilder: (context, index) {
              if (index == 0) return MistakeSummaryCard(summary: data.summary);
              if (index == 1) {
                return MistakeClassFilter(
                  classCodes: data.classCodes,
                  selected: data.classCode,
                  onSelected: controller.selectClass,
                );
              }
              if (!showRows) {
                return _ListMessage(data: data, controller: controller);
              }
              final entry =
                  data.entries[index - MistakeBankScreen._leadingItems];
              return MistakeRow(
                key: ValueKey('mistake-${entry.questionId}'),
                entry: entry,
                onTap: () => onOpenEntry(entry),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            gap + inset,
            inset,
            gap + inset,
            inset + gap + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (start == MistakePracticeStart.failed)
                const _Notice(
                  AppAlert(
                    tone: AppAlertTone.error,
                    title: MistakePracticeStarter.failureTitle,
                    message: MistakePracticeStarter.failureMessage,
                  ),
                ),
              if (start == MistakePracticeStart.nothingToPractise)
                const _Notice(
                  AppAlert(
                    tone: AppAlertTone.info,
                    title: MistakePracticeStarter.nothingTitle,
                    message: MistakePracticeStarter.nothingMessage,
                  ),
                ),
              AppButton(
                label: MistakeBankScreen.practiceLabel,
                expand: true,
                onPressed:
                    data.dueCount > 0 && start != MistakePracticeStart.starting
                    ? onPractice
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What stands in the list's place under the chips: a loader while the class
/// loads, an error with its retry, or "no questions" for a class without any.
class _ListMessage extends StatelessWidget {
  const _ListMessage({required this.data, required this.controller});

  final MistakeBankData data;
  final MistakeBankController controller;

  @override
  Widget build(BuildContext context) {
    return switch (data.listStatus) {
      MistakeListStatus.loading => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      ),
      MistakeListStatus.failed => ErrorState(onRetry: controller.retryList),
      // A class says which one has no questions; All (the bank emptied since
      // the page loaded) says there are none.
      MistakeListStatus.ready => EmptyState(
        title: switch (data.classCode) {
          final code? => MistakeBankScreen.classEmptyTitle(code),
          null => MistakeBankScreen.emptyTitle,
        },
      ),
    };
  }
}

/// A notice over the practice button, [inset] above it.
class _Notice extends StatelessWidget {
  const _Notice(this.alert);

  final AppAlert alert;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: MistakeBankScreen.inset),
    child: alert,
  );
}
