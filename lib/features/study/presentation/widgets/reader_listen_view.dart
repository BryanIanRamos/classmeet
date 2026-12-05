import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/illustrated_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/reader.dart';
import '../../application/listen_controller.dart';
import '../../application/reader_controller.dart';
import 'listen_controls.dart';
import 'listen_paragraph.dart';
import 'listen_paragraphs.dart';
import 'listen_speed_chips.dart';
import 'listen_transcript.dart';

/// The reader's Listen mode (frame 89): the transcript read aloud, with its
/// sentence being read on a band, the position bar, skip and play buttons,
/// and the playback speed.
///
/// A card ([ListenCard]) holds the title ("Week 1 · Computer Basics"), the
/// transcript, the scrubber and the buttons; "Playback speed" and its chips
/// ([ListenSpeedChips]) sit right under it (its own 12 of padding are the
/// space). On the phone the transcript is read aloud by its text to speech,
/// sentence by sentence; elsewhere a timer plays it silently
/// ([ListenController]).
///
/// Loading shows a loader; a failed load an [ErrorState] that loads the
/// transcript again; a transcript with no sentences an [EmptyState]
/// (provisional, GAP-21). Leaving the mode stops the playback.
///
/// The view scrolls on its own inside the reader and leaves room for the
/// bottom safe area. It starts 16 below the tab row (spec 89, "Frame 1250").
class ReaderListenView extends ConsumerWidget {
  const ReaderListenView({super.key, required this.materialId});

  final String materialId;

  /// Space above the card (spec 89: 16 under the tab row).
  static const topGap = AppSpacing.md;

  /// Height of "Playback speed" with its chips (spec 89 "Frame 1155": 12 +
  /// 36 + 36 + 12).
  static const speedHeight = 96.0;

  /// The room the design leaves under "Playback speed": its 69 high spacer
  /// (spec 89, "Spacer") and the frame's 16 of padding. The 24 high home
  /// indicator after them is the bottom safe area here.
  static const bottomRoom = 69.0 + AppSpacing.md;

  /// Everything of the design that is not the transcript area, top to bottom
  /// (the area itself is 128 + the room for the bands).
  static const _chrome =
      topGap +
      ListenCard.artHeight +
      ListenCard.titleHeight +
      (ListenCard.rowGap - ListenParagraph.bandOutsetTop) +
      (ListenCard.rowGap - ListenParagraph.bandOutsetBottom) +
      ListenCard.controlsHeight +
      ListenCard.bottomPadding +
      speedHeight +
      bottomRoom;

  /// The tallest the transcript area gets: the design's 128 (grown with the
  /// text scale, so it shows as many lines), plus, on a screen taller than the
  /// design, as many whole lines as fit in the height that is left once the
  /// rest of the design is in.
  static double transcriptMaxHeight({
    required double viewportHeight,
    required double bottomInset,
    required TextScaler scaler,
  }) {
    final designed =
        scaler.scale(ListenCard.textHeight) +
        ListenParagraph.bandOutsetTop +
        ListenParagraph.bandOutsetBottom;
    if (!viewportHeight.isFinite) return designed;
    final line = scaler.scale(ListenCard.lineHeight);
    final spare = viewportHeight - bottomInset - _chrome - designed;
    return designed + line * math.max(0, (spare / line).floor());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listenControllerProvider(materialId);
    final transcript = ref.watch(provider.select((s) => s.transcript));
    if (transcript.hasError && !transcript.isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(onRetry: ref.read(provider.notifier).reload),
        ),
      );
    }
    final value = transcript.value;
    if (value == null) return const Center(child: AppLoader());
    if (value.sentences.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: EmptyState(
            title: 'Nothing to listen to yet',
            message: 'This reviewer has no transcript to play yet.',
          ),
        ),
      );
    }
    return _ListenBody(materialId: materialId);
  }
}

/// The loaded view: the card, then "Playback speed", scrolling together.
class _ListenBody extends ConsumerWidget {
  const _ListenBody({required this.materialId});

  final String materialId;

  /// "Week 1 · Computer Basics"; just the title for a material without a
  /// week; null before the material is loaded.
  static String? titleOf(ReaderState? reader) {
    final material = reader?.material;
    if (material == null) return null;
    return material.week == null
        ? material.title
        : 'Week ${material.week} · ${material.title}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentences = ref.watch(
      listenControllerProvider(materialId).select((s) => s.sentences),
    );
    // The transcript has no paragraphs of its own; the reviewer's text has.
    final reader = ref.watch(readerControllerProvider(materialId)).value;
    final paragraphs = groupListenSentences(sentences, [
      for (final section in reader?.sections ?? const <ReaderSection>[])
        ...section.paragraphs,
    ]);
    return LayoutBuilder(
      builder: (context, constraints) {
        final transcriptMax = ReaderListenView.transcriptMaxHeight(
          viewportHeight: constraints.maxHeight,
          bottomInset: MediaQuery.paddingOf(context).bottom,
          scaler: MediaQuery.textScalerOf(context),
        );
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            top: ReaderListenView.topGap,
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListenCard(
                materialId: materialId,
                title: titleOf(reader),
                paragraphs: paragraphs,
                transcriptMaxHeight: transcriptMax,
              ),
              ListenSpeedChips(materialId: materialId),
            ],
          ),
        );
      },
    );
  }
}

/// The Sage-50 card of Listen mode (frame 89, "Frame 1238"): the title in B3
/// Bold, the transcript, then the scrubber and the buttons, 16 apart.
///
/// 396 × 394 on the 428 frame, radius 16, the content 16 from the sides.
/// The card's art (Ollie listening among clouds,
/// [AppImages.studyListenCard]) takes the [artHeight] above the title. It
/// scales with the card's width from the top: a card taller than the
/// design's (narrow screens, large text) never zooms it, so the clouds stay
/// above the title, and the art's own Sage-50 runs into the card's fill.
///
/// The card grows when the text or the transcript area is taller than the
/// design's.
class ListenCard extends StatelessWidget {
  const ListenCard({
    super.key,
    required this.materialId,
    required this.title,
    required this.paragraphs,
    required this.transcriptMaxHeight,
  });

  final String materialId;

  /// "Week 1 · Computer Basics"; null leaves it out.
  final String? title;

  final List<ListenParagraphRange> paragraphs;

  /// The tallest the transcript area gets, see
  /// [ReaderListenView.transcriptMaxHeight].
  final double transcriptMaxHeight;

  /// Height of the card in the design.
  static const designHeight = 394.0;

  /// Room above the title for the art (spec 89: the title is 85 from the
  /// top).
  static const artHeight = 85.0;

  /// Room under the buttons (spec 89: 394 - 85 - 287).
  static const bottomPadding = 22.0;

  /// Space between the card's edge and the title, the scrubber and the
  /// buttons (spec 89: 16).
  static const sidePadding = AppSpacing.md;

  /// Height of the title line (spec 89: B3 Bold, 20).
  static const titleHeight = 20.0;

  /// Height of the transcript's text in the design (spec 89: 128, eight
  /// lines).
  static const textHeight = 128.0;

  /// Height of a line of the transcript (spec 89: C1, 16).
  static const lineHeight = 16.0;

  /// Space between the title, the transcript and the scrubber (spec 89: 16).
  static const rowGap = AppSpacing.md;

  /// Space between the scrubber and the buttons (spec 89: 12).
  static const controlsGap = AppSpacing.sm;

  /// Height of the scrubber and the buttons with the gap between (spec 89
  /// "Frame 1249": 42 + 12 + 53).
  static const controlsHeight = 107.0;

  @override
  Widget build(BuildContext context) {
    // The transcript area has its band room inside it, so the gaps around it
    // are that much less.
    const gapAbove = rowGap - ListenParagraph.bandOutsetTop;
    const gapBelow = rowGap - ListenParagraph.bandOutsetBottom;
    final line = title;
    return IllustratedCard(
      art: AppImages.studyListenCard,
      artAlignment: Alignment.topCenter,
      artFit: BoxFit.fitWidth,
      color: AppColors.sage50,
      padding: const EdgeInsets.only(top: artHeight, bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (line != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: sidePadding),
              child: Text(
                line,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.b3Bold.copyWith(
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: gapAbove),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: sidePadding - ListenParagraph.bandOutsetX,
            ),
            child: ListenTranscript(
              materialId: materialId,
              paragraphs: paragraphs,
              maxHeight: transcriptMaxHeight,
            ),
          ),
          const SizedBox(height: gapBelow),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: sidePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListenProgress(materialId: materialId),
                const SizedBox(height: controlsGap),
                ListenControls(materialId: materialId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
