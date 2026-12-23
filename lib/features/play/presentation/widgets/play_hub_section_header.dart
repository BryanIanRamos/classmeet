import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// A section title with a short text at its end (frame 122, "Frame 26"):
/// "Choose your game mode" with "4 modes", and "My quizzes" with the "View
/// all" link.
///
/// The title is B2 (16/24 Medium) in the primary text colour and the end text
/// B3 in Sage-500, centred on the line; the line is 24 tall. A count and a link
/// look the same: pass [onTrailingTap] to make the end text a link (its tap
/// target is the full line, 24 tall). `SectionHeader` in core titles with S1,
/// which these sections do not use.
class PlayHubSectionHeader extends StatelessWidget {
  const PlayHubSectionHeader({
    super.key,
    required this.title,
    required this.trailing,
    this.onTrailingTap,
  });

  final String title;

  /// The text at the end: a count or a link label.
  final String trailing;

  /// Makes [trailing] a link. Null leaves it plain text.
  final VoidCallback? onTrailingTap;

  /// Space between the title and the end text (spec: gap 10).
  static const gap = 10.0;

  /// Height of the line: the title's B2 line (spec: 24).
  static const lineHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget end = Text(
      trailing,
      maxLines: 1,
      style: AppTypography.b3.copyWith(color: colors.textSecondaryAccent),
    );
    if (onTrailingTap case final onTap?) {
      end = Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: lineHeight),
            child: Center(widthFactor: 1, heightFactor: 1, child: end),
          ),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.b2.copyWith(color: colors.textPrimary),
            ),
          ),
        ),
        const SizedBox(width: gap),
        end,
      ],
    );
  }
}
