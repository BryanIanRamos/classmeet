import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/reader_pages_providers.dart';
import 'reader_summary_screen.dart';

/// A reviewer's worked example (v2 CS11, `/study/reader/:id/example`): what
/// "Example" in the reader's toolbar (87) and "Give an example" in "Explain
/// simply" (91) open (INC-77).
///
/// A status page titled with the reviewer ("Computer Basics"): a Sage card
/// ("WEEK 1 · WORKED EXAMPLE", the example's title "From keystroke to
/// screen", its intro, the open book), one row per step, numbered ("01 ·
/// Input" over "You press a key on the keyboard."), 10 apart, and "Back to
/// reader" pinned at the bottom.
///
/// The page loads under a loader; a failed load shows an [ErrorState] with a
/// retry, and a reviewer without an example an [EmptyState] (provisional,
/// GAP-53). Back and "Back to reader" return to the reader.
class WorkedExampleScreen extends ConsumerWidget {
  const WorkedExampleScreen({super.key, required this.materialId});

  final String materialId;

  static const fallbackTitle = 'Worked example';
  static const eyebrowKind = 'WORKED EXAMPLE';
  static const backLabel = ReaderSummaryScreen.backLabel;

  /// Provisional copy of a reviewer without an example (GAP-53).
  static const emptyTitle = 'No worked example yet';
  static const emptyMessage =
      'Step-by-step examples for this reviewer show up here.';

  /// "01 · Input": a step's title with its two-digit number.
  static String stepTitle(int index, String title) =>
      '${(index + 1).toString().padLeft(2, '0')} · $title';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(workedExampleProvider(materialId));

    final String title;
    final Widget card;
    final List<Widget> children;
    if (view.value case final value?) {
      final (:material, :example) = value;
      title = material.title;
      if (example == null) {
        card = const EmptyState(title: emptyTitle, message: emptyMessage);
        children = const [];
      } else {
        card = AppStatusCard(
          eyebrow: readerPageEyebrow(material, eyebrowKind),
          title: example.title,
          body: example.intro,
          icon: AppIcons.bookOpen,
        );
        children = [
          for (final (i, step) in example.steps.indexed)
            AppInfoRow(title: stepTitle(i, step.title), caption: step.detail),
        ];
      }
    } else if (view.hasError && !view.isLoading) {
      title = fallbackTitle;
      card = ErrorState(
        onRetry: () => ref.invalidate(workedExampleProvider(materialId)),
      );
      children = const [];
    } else {
      title = fallbackTitle;
      card = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
      children = const [];
    }

    return StatusScaffold(
      title: title,
      onBack: () => backToReader(context, materialId),
      card: card,
      primaryLabel: backLabel,
      onPrimary: () => backToReader(context, materialId),
      children: children,
    );
  }
}
