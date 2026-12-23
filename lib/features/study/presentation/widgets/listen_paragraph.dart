import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// One paragraph of the transcript in Listen mode (frame 89): C1 text in
/// Grey-900 whose sentences run on, with the sentence being read on a
/// Sage-100 band.
///
/// The band is drawn behind the text, so the text does not move when the
/// reading goes on to the next sentence. It follows the sentence's lines, one
/// rounded band per line, and reaches [bandOutsetX] past the text on each
/// side, [bandOutsetTop] above it and [bandOutsetBottom] below it (spec 89,
/// "Rectangle 27": 20 high and 310 wide around one 16 high line of text 300
/// wide, radius 20). A side that touches the next or the previous sentence on
/// the same line only reaches [sharedEdgeOutset], so the band does not cover
/// its neighbour. The paragraph needs that much room around it to show the
/// whole band.
///
/// Tapping a sentence calls [onSentenceTap] with its index in [sentences].
class ListenParagraph extends StatelessWidget {
  const ListenParagraph({
    super.key,
    required this.sentences,
    required this.onSentenceTap,
    this.current,
    this.anchorKey,
  });

  /// The texts of the paragraph's sentences, in reading order.
  final List<String> sentences;

  /// The index in [sentences] of the sentence being read, or null.
  final int? current;

  final ValueChanged<int> onSentenceTap;

  /// Put on an empty box over the current sentence's bands, so the transcript
  /// can scroll to it.
  final Key? anchorKey;

  /// The band reaches this far past the text, left and right (spec 89: the
  /// 310 wide band around text that is 300 wide).
  static const bandOutsetX = 5.0;

  /// The band reaches this far above the text line (spec 89: the 20 high band
  /// starts 1 above the 16 high line).
  static const bandOutsetTop = 1.0;

  /// The band reaches this far below the text line (spec 89: and ends 3
  /// below it).
  static const bandOutsetBottom = 3.0;

  /// Corner radius of the band (spec 89: 20); a band is only as high as a
  /// line, so it ends in a half circle.
  static const bandRadius = AppRadii.lg;

  /// How far a band reaches towards a sentence on the same line.
  static const sharedEdgeOutset = 1.0;

  /// The paragraph's text style; its line height is the spec's 16.
  static TextStyle styleOf(BuildContext context) =>
      AppTypography.c1.copyWith(color: context.colors.textPrimary);

  /// Between two sentences of a paragraph.
  static const _separator = ' ';

  /// Where each sentence starts and ends in the paragraph's text.
  List<TextRange> get _ranges {
    final ranges = <TextRange>[];
    var offset = 0;
    for (final sentence in sentences) {
      ranges.add(TextRange(start: offset, end: offset + sentence.length));
      offset += sentence.length + _separator.length;
    }
    return ranges;
  }

  TextPainter _layout(BuildContext context, double width) {
    return TextPainter(
      text: TextSpan(text: sentences.join(_separator), style: styleOf(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
  }

  /// The boxes of the lines of the sentence in [range].
  List<TextBox> _lines(TextPainter painter, TextRange range) =>
      painter.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
        boxHeightStyle: BoxHeightStyle.max,
      );

  /// The bands of the sentence with the index [index], as rectangles in the
  /// paragraph.
  List<Rect> _bands(TextPainter painter, int index) {
    final ranges = _ranges;
    final lines = _lines(painter, ranges[index]);
    if (lines.isEmpty) return const [];
    // Whether the sentence next to this one shares a line with its edge.
    bool sharesLine(int neighbour, TextBox line) {
      if (neighbour < 0 || neighbour >= ranges.length) return false;
      final box = _lines(painter, ranges[neighbour]);
      if (box.isEmpty) return false;
      final other = neighbour < index ? box.last : box.first;
      return (other.top - line.top).abs() < 1;
    }

    return [
      for (var i = 0; i < lines.length; i++)
        Rect.fromLTRB(
          lines[i].left -
              (i == 0 && sharesLine(index - 1, lines[i])
                  ? sharedEdgeOutset
                  : bandOutsetX),
          lines[i].top - bandOutsetTop,
          lines[i].right +
              (i == lines.length - 1 && sharesLine(index + 1, lines[i])
                  ? sharedEdgeOutset
                  : bandOutsetX),
          lines[i].bottom + bandOutsetBottom,
        ),
    ];
  }

  void _onTap(BuildContext context, double width, Offset at) {
    final painter = _layout(context, width);
    final offset = painter.getPositionForOffset(at).offset;
    painter.dispose();
    final ranges = _ranges;
    var tapped = 0;
    for (var i = 1; i < ranges.length; i++) {
      if (ranges[i].start > offset) break;
      tapped = i;
    }
    onSentenceTap(tapped);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final index = current;
        var bands = const <Rect>[];
        if (index != null && index >= 0 && index < sentences.length) {
          final painter = _layout(context, width);
          bands = _bands(painter, index);
          painter.dispose();
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _onTap(context, width, details.localPosition),
          child: SizedBox(
            width: width,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final band in bands)
                  Positioned.fromRect(
                    rect: band,
                    child: const DecoratedBox(
                      key: ValueKey('listen-band'),
                      decoration: BoxDecoration(
                        color: AppColors.sage100,
                        borderRadius: BorderRadius.all(
                          Radius.circular(bandRadius),
                        ),
                      ),
                    ),
                  ),
                if (bands.isNotEmpty)
                  Positioned.fromRect(
                    rect: bands.fold(
                      bands.first,
                      (box, band) => box.expandToInclude(band),
                    ),
                    child: SizedBox(key: anchorKey),
                  ),
                Text(sentences.join(_separator), style: styleOf(context)),
              ],
            ),
          ),
        );
      },
    );
  }
}
