import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';

/// The lo-fi tab bar of a class page (CF2–CF6: Stream · Materials ·
/// Quizzes · People) and of a review center (CF7: Programs · Schedule · Mock
/// exams · News): [tabs] in equal parts, each label over a line: the
/// selected one 3 Sage-500, the others 1 Grey-50.
///
/// Not [AppTabs]: its underline tabs (screens 92, 93) set 16 pt labels 12
/// in from each side, so "Materials" does not fit a quarter of the page,
/// even at 428. Drawn 13/700 Grey-900 selected and 13/500 Grey-500 (lo-fi,
/// INC-86), the labels map to B3 bold and B4; 8 between label and line,
/// lines radius 2, top-aligned. Long labels end in an ellipsis.
class ClassTabBar<T extends Enum> extends StatelessWidget {
  const ClassTabBar({
    super.key,
    required this.tabs,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final List<T> tabs;
  final String Function(T tab) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  static const selectedLineHeight = 3.0;
  static const lineHeight = 1.0;
  static const _lineRadius = Radius.circular(2);

  /// The tab box for [tab].
  static ValueKey<String> keyOf(Enum tab) =>
      ValueKey<String>('class-tab-${tab.name}');

  /// The line under [tab].
  static ValueKey<String> lineKeyOf(Enum tab) =>
      ValueKey<String>('class-tab-line-${tab.name}');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final tab in tabs)
          Expanded(
            // 29 tall; the touch target and node grow to 48 (13.3).
            child: AppTapTarget(
              child: Semantics(
                button: true,
                selected: tab == selected,
                child: GestureDetector(
                  key: keyOf(tab),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(tab),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        labelOf(tab),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tab == selected
                            ? AppTypography.b3Bold.copyWith(
                                color: colors.textPrimary,
                              )
                            : AppTypography.b4.copyWith(
                                color: colors.textSecondary,
                              ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        key: lineKeyOf(tab),
                        height: tab == selected
                            ? selectedLineHeight
                            : lineHeight,
                        decoration: BoxDecoration(
                          color: tab == selected
                              ? AppColors.sage500
                              : AppColors.grey50,
                          borderRadius: const BorderRadius.all(_lineRadius),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
