import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/create.dart';

/// One tool of the Create sheet (119) and the Create screen (121): its icon,
/// name and caption, what it costs, and a chevron ("Frame 28" in both specs).
///
/// Grey-50 fill, radius 16, padding 12, 64 tall when the name and the caption
/// each fit on one line. The icon is 24 in Sage-500, 12 before the text; the
/// name is Inter B1 over the C1 caption. The cost sits before the chevron,
/// which is 24 in a 40 slot, Sage-500:
///
/// - a paid tool shows a 16 coins icon and the number, Button/Tiny in
///   Talon-500 (the DS "Badge & Chip" Tiny, padded 8 each side; the spec
///   spaces the number with three blanks, drawn here as a 6 gap);
/// - Reading summaries read "free today": Talon-500 in the sheet but Sprout-500
///   on the screen, so each takes [freeTodayColor]; the Manual quiz reads
///   "free" in Sage-500 in both.
///
/// The frames draw Flashcards in Sage-500 with white content. Nothing in the
/// copy says it is selected, so it is read as the pressed look (INC-2): the
/// row takes it while the finger is down, or whenever [highlighted] is set
/// (the renders hold it on Flashcards, as the frames show). Pressed: Sage-500
/// fill, white icon, name and chevron, the caption white at 60 % and the cost
/// Grey-300 (a free label too).
///
/// A narrow screen or a large text size wraps the name and the caption and
/// the row grows; the cost and the chevron keep their place, centred on the
/// row. Screen readers hear one button: "Quizzes, Test your knowledge as you
/// go, costs 2 talons" ([semanticLabelFor]).
class CreateToolRow extends StatefulWidget {
  const CreateToolRow({
    super.key,
    required this.tool,
    required this.onTap,
    this.freeTodayColor = AppColors.talon500,
    this.highlighted = false,
  });

  /// Height of a row whose texts are one line each (specs 119 and 121,
  /// "Frame 28").
  static const minHeight = 64.0;

  /// Corner radius of the row (spec: 16).
  static const radius = AppRadii.md;

  /// Padding inside the row (spec: 12).
  static const padding = AppSpacing.sm;

  /// Size of the tool icon, and the gap to the text (spec: 24, gap 12).
  static const iconSize = 24.0;
  static const iconGap = AppSpacing.sm;

  /// Size of the coins icon in the cost, and its gap to the number (the spec
  /// pads the number with three blanks, about 6).
  static const costIconSize = 16.0;
  static const costIconGap = 6.0;

  /// Space around the cost (the "Badge & Chip" Tiny padding of 8).
  static const costPadding = AppSpacing.xs;

  /// The slot the chevron sits in, and the chevron itself (spec: a 40 button
  /// holding a 24 icon).
  static const chevronSlot = 40.0;
  static const chevronSize = 24.0;

  final CreateTool tool;
  final VoidCallback onTap;

  /// Colour of "free today": Talon-500 in the sheet (119), Sprout-500 on the
  /// screen (121).
  final Color freeTodayColor;

  /// Draws the pressed look without a touch.
  final bool highlighted;

  /// The tool's icon (specs 119 and 121). Flashcards use Figma's `layers-3`,
  /// which shares the `layers` glyph (INC-10); Reading summaries and the
  /// Manual quiz both use `book-open`; the Manual reviewer (D-41) uses
  /// `notebook-pen`.
  static IconData iconFor(CreateTool tool) => switch (tool) {
    CreateTool.quizzes => AppIcons.clipboardCheck,
    CreateTool.flashcards => AppIcons.layers,
    CreateTool.visualSummaries => AppIcons.network,
    CreateTool.stepByStep => AppIcons.alignLeft,
    CreateTool.readingSummaries || CreateTool.manualQuiz => AppIcons.bookOpen,
    CreateTool.manualReviewer => AppIcons.notebookPen,
  };

  /// The cost as the row shows it: the talon number, "free today" for the
  /// reading summaries (one free a day) or "free".
  static String costLabelFor(CreateTool tool) => switch (tool.talonCost) {
    final cost? => '$cost',
    null when tool == CreateTool.readingSummaries => 'free today',
    null => 'free',
  };

  /// What a screen reader says for [tool]: its name, its caption and the cost.
  static String semanticLabelFor(CreateTool tool) {
    final cost = switch (tool.talonCost) {
      final cost? => 'costs ${countNoun(cost, 'talon')}',
      null => costLabelFor(tool),
    };
    return '${tool.label}, ${tool.caption}, $cost';
  }

  @override
  State<CreateToolRow> createState() => _CreateToolRowState();
}

class _CreateToolRowState extends State<CreateToolRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tool = widget.tool;
    final pressed = widget.highlighted || _pressed;
    final iconColor = pressed ? colors.iconWhite : colors.iconSecondaryAccent;
    return Semantics(
      button: true,
      label: CreateToolRow.semanticLabelFor(tool),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: pressed ? AppColors.sage500 : colors.surfaceLightGrey,
            borderRadius: const BorderRadius.all(
              Radius.circular(CreateToolRow.radius),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CreateToolRow.minHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.all(CreateToolRow.padding),
              child: Row(
                children: [
                  Icon(
                    CreateToolRow.iconFor(tool),
                    size: CreateToolRow.iconSize,
                    color: iconColor,
                  ),
                  const SizedBox(width: CreateToolRow.iconGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tool.label,
                          style: AppTypography.interB1.copyWith(
                            color: pressed
                                ? colors.textPrimaryWhite
                                : colors.textPrimary,
                          ),
                        ),
                        Text(
                          tool.caption,
                          style: AppTypography.c1.copyWith(
                            color: pressed
                                ? colors.textSecondaryWhite
                                : colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Cost(
                    tool: tool,
                    freeTodayColor: widget.freeTodayColor,
                    pressed: pressed,
                  ),
                  SizedBox.square(
                    dimension: CreateToolRow.chevronSlot,
                    child: Center(
                      child: Icon(
                        AppIcons.chevronRight,
                        size: CreateToolRow.chevronSize,
                        color: iconColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The cost of a tool before its chevron: coins and a number, or a free label.
class _Cost extends StatelessWidget {
  const _Cost({
    required this.tool,
    required this.freeTodayColor,
    required this.pressed,
  });

  final CreateTool tool;
  final Color freeTodayColor;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = CreateToolRow.costLabelFor(tool);
    const style = AppTypography.buttonTiny;
    final Widget content;
    if (tool.talonCost == null) {
      final color = pressed
          ? colors.textLightGrey
          : tool == CreateTool.readingSummaries
          ? freeTodayColor
          : colors.textSecondaryAccent;
      content = Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: style.copyWith(color: color),
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppIcons.coins,
            size: CreateToolRow.costIconSize,
            color: pressed ? colors.iconLightGrey : colors.iconWarning,
          ),
          const SizedBox(width: CreateToolRow.costIconGap),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: style.copyWith(
              color: pressed ? colors.textLightGrey : colors.textWarning,
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CreateToolRow.costPadding,
      ),
      child: content,
    );
  }
}
