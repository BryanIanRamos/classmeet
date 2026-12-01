import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/reader.dart';
import '../../application/listen_controller.dart';
import 'listen_paragraph.dart';
import 'listen_paragraphs.dart';

/// The transcript in Listen mode (frame 89, "Frame 1150"): its paragraphs
/// one under the other, a blank line (16) apart, in a scroll area at most
/// [maxHeight] high (the design's text is 128 high; a transcript shorter than
/// that shrinks the area).
///
/// The sentence being read is on a band ([ListenParagraph]). When the reading
/// goes on to another sentence, or the student jumps to one, the area scrolls
/// (animated) to bring it into view, if it is not in view already.
/// Tapping a sentence moves the audio to its start.
///
/// The area leaves [ListenParagraph.bandOutsetX] at the sides, and
/// [ListenParagraph.bandOutsetTop] and [ListenParagraph.bandOutsetBottom] above
/// and below, of room around the text, inside it, for the bands, so the text
/// is that far in from the area's edges.
class ListenTranscript extends ConsumerStatefulWidget {
  const ListenTranscript({
    super.key,
    required this.materialId,
    required this.paragraphs,
    required this.maxHeight,
  });

  final String materialId;

  /// The transcript's paragraphs, as sentence ranges.
  final List<ListenParagraphRange> paragraphs;

  /// The tallest the area gets, the room for the bands included.
  final double maxHeight;

  /// Space between two paragraphs (spec 89: a blank line, 16).
  static const paragraphGap = AppSpacing.md;

  /// How long the scroll to the current sentence takes.
  static const revealDuration = Duration(milliseconds: 300);

  @override
  ConsumerState<ListenTranscript> createState() => _ListenTranscriptState();
}

class _ListenTranscriptState extends ConsumerState<ListenTranscript> {
  final _scroll = ScrollController();

  /// On the box over the current sentence, in whichever paragraph it is.
  final _anchor = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(animate: false),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls so the current sentence is in view: the top of its band at the
  /// top of the area, unless it is in view already.
  void _reveal({required bool animate}) {
    if (!mounted || !_scroll.hasClients) return;
    final anchor = _anchor.currentContext?.findRenderObject();
    if (anchor == null || !anchor.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(anchor);
    if (viewport == null) return;
    final position = _scroll.position;
    final atTop = viewport.getOffsetToReveal(anchor, 0).offset;
    final atBottom = viewport.getOffsetToReveal(anchor, 1).offset;
    if (position.pixels >= atBottom && position.pixels <= atTop) return;
    final target = atTop.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (animate) {
      unawaited(
        position.animateTo(
          target,
          duration: ListenTranscript.revealDuration,
          curve: Curves.easeOut,
        ),
      );
    } else {
      position.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = listenControllerProvider(widget.materialId);
    final sentences = ref.watch(provider.select((s) => s.sentences));
    final current = ref.watch(provider.select((s) => s.currentIndex));
    ref.listen(provider.select((s) => s.currentIndex), (previous, next) {
      if (next == null || next == previous) return;
      // After the frame that moves the band.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(animate: true),
      );
    });
    final controller = ref.read(provider.notifier);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: SingleChildScrollView(
        key: const ValueKey('listen-transcript'),
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(
          ListenParagraph.bandOutsetX,
          ListenParagraph.bandOutsetTop,
          ListenParagraph.bandOutsetX,
          ListenParagraph.bandOutsetBottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var p = 0; p < widget.paragraphs.length; p++) ...[
              if (p > 0) const SizedBox(height: ListenTranscript.paragraphGap),
              _paragraph(widget.paragraphs[p], sentences, current, controller),
            ],
          ],
        ),
      ),
    );
  }

  Widget _paragraph(
    ListenParagraphRange range,
    List<TranscriptSentence> sentences,
    int? current,
    ListenController controller,
  ) {
    final here =
        current != null && current >= range.start && current < range.end;
    return ListenParagraph(
      sentences: [
        for (var i = range.start; i < range.end; i++) sentences[i].text,
      ],
      current: here ? current - range.start : null,
      anchorKey: here ? _anchor : null,
      onSentenceTap: (i) => controller.seek(sentences[range.start + i].start),
    );
  }
}
