import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/learning_progress.dart';

/// How large a [TopicMasteryBar]'s text is.
enum TopicMasteryBarSize {
  /// AP9 "Topics": B4 semibold over the bar, the value C1 (drawn 13/600 and
  /// 12/400), with "· needs review".
  compact,

  /// AP10: S2 and B3 bold (drawn 15/600 and 14/700), the value alone.
  large,
}

/// A topic's name and score over a bar: "Trees", "45% · needs review"
/// (AP9), "Networks", "30%" (AP10). The bar is the DS progress bar (8 tall,
/// Sage-500 on Grey-200; the lo-fi draws a Grey-50 track), 6 under the text.
class TopicMasteryBar extends StatelessWidget {
  const TopicMasteryBar({
    super.key,
    required this.topic,
    this.size = TopicMasteryBarSize.compact,
  });

  static const _gap = 6.0;

  final TopicMastery topic;
  final TopicMasteryBarSize size;

  /// "90%", or "45% · needs review" on the compact bar.
  static String valueOf(TopicMastery topic, TopicMasteryBarSize size) {
    final percent = '${(topic.score * 100).round()}%';
    return size == TopicMasteryBarSize.compact && topic.needsReview
        ? '$percent · needs review'
        : percent;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final compact = size == TopicMasteryBarSize.compact;
    final nameStyle = compact
        ? AppTypography.b4.copyWith(fontWeight: FontWeight.w600)
        : AppTypography.s2;
    final valueStyle = compact ? AppTypography.c1 : AppTypography.b3Bold;
    return Semantics(
      label: '${topic.name}, ${valueOf(topic, size)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  topic.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: nameStyle.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: _gap * 2),
              Text(
                valueOf(topic, size),
                style: valueStyle.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: _gap),
          AppProgressBar(value: topic.score),
        ],
      ),
    );
  }
}
