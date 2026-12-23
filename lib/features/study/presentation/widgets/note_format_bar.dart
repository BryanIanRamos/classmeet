import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/note_lists.dart';
import '../../../../data/models/styled_text.dart';
import 'note_styles.dart';
import 'rich_notes_controller.dart';

/// The formatting bar of the reviewer editor (D-42, no frame, INC-115),
/// pinned over the keyboard while a notes field is being written.
///
/// A white bar with a Grey-200 line on top and six icon buttons: Bold,
/// Italic, Colour, Size, Bullets and Numbers. A button is filled Sage while
/// its look is on for the selection (or for the next typed text, at a
/// cursor); a list button while the selected lines are that list. Colour
/// opens a row of swatches over the buttons (Default and the five
/// [NoteStyles] colours, 28 across, a check on the current one); Size opens
/// Small / Normal / Large chips. Picking one closes the row.
///
/// The bar counts as part of the text field for taps, so using it keeps
/// the keyboard up and the selection as it was.
class NoteFormatBar extends StatefulWidget {
  const NoteFormatBar({super.key, required this.controller});

  final RichNotesController controller;

  static const boldLabel = 'Bold';
  static const italicLabel = 'Italic';
  static const colourLabel = 'Text colour';
  static const sizeLabel = 'Text size';
  static const bulletsLabel = 'Bullet list';
  static const numbersLabel = 'Numbered list';

  static const barKey = ValueKey('note-format-bar');
  static const boldKey = ValueKey('note-format-bold');
  static const italicKey = ValueKey('note-format-italic');
  static const colourKey = ValueKey('note-format-colour');
  static const sizeKey = ValueKey('note-format-size');
  static const bulletsKey = ValueKey('note-format-bullets');
  static const numbersKey = ValueKey('note-format-numbers');
  static ValueKey<String> tintKeyOf(TextTint tint) =>
      ValueKey('note-tint-${tint.name}');
  static ValueKey<String> sizeKeyOf(TextSize size) =>
      ValueKey('note-size-${size.name}');

  /// Width of a colour swatch.
  static const swatchSize = 28.0;

  /// Width of the ring around the current swatch.
  static const swatchRingWidth = 2.0;

  /// The check on the current swatch.
  static const checkSize = 16.0;

  @override
  State<NoteFormatBar> createState() => _NoteFormatBarState();
}

enum _Panel { none, colour, size }

class _NoteFormatBarState extends State<NoteFormatBar> {
  var _panel = _Panel.none;

  void _toggle(_Panel panel) =>
      setState(() => _panel = _panel == panel ? _Panel.none : panel);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return TextFieldTapRegion(
      child: DecoratedBox(
        key: NoteFormatBar.barKey,
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.grey200)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xxs,
          ),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final marks = controller.currentMarks;
              final list = controller.currentList;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_panel == _Panel.colour) _swatches(context, marks.tint),
                  if (_panel == _Panel.size) _sizes(marks.size),
                  Row(
                    children: [
                      _button(
                        key: NoteFormatBar.boldKey,
                        icon: AppIcons.bold,
                        label: NoteFormatBar.boldLabel,
                        on: marks.bold,
                        onPressed: controller.toggleBold,
                      ),
                      _button(
                        key: NoteFormatBar.italicKey,
                        icon: AppIcons.italic,
                        label: NoteFormatBar.italicLabel,
                        on: marks.italic,
                        onPressed: controller.toggleItalic,
                      ),
                      _button(
                        key: NoteFormatBar.colourKey,
                        icon: AppIcons.palette,
                        label: NoteFormatBar.colourLabel,
                        on: _panel == _Panel.colour,
                        onPressed: () => _toggle(_Panel.colour),
                      ),
                      _button(
                        key: NoteFormatBar.sizeKey,
                        icon: AppIcons.aLargeSmall,
                        label: NoteFormatBar.sizeLabel,
                        on: _panel == _Panel.size,
                        onPressed: () => _toggle(_Panel.size),
                      ),
                      _button(
                        key: NoteFormatBar.bulletsKey,
                        icon: AppIcons.list,
                        label: NoteFormatBar.bulletsLabel,
                        on: list == ListKind.bullet,
                        onPressed: () => controller.toggleList(ListKind.bullet),
                      ),
                      _button(
                        key: NoteFormatBar.numbersKey,
                        icon: AppIcons.listOrdered,
                        label: NoteFormatBar.numbersLabel,
                        on: list == ListKind.numbered,
                        onPressed: () =>
                            controller.toggleList(ListKind.numbered),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _button({
    required Key key,
    required IconData icon,
    required String label,
    required bool on,
    required VoidCallback onPressed,
  }) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.xs),
    child: Semantics(
      toggled: on,
      child: AppButton.icon(
        key: key,
        icon: icon,
        semanticLabel: label,
        onPressed: onPressed,
        size: AppButtonSize.medium,
        style: on ? AppButtonStyle.filled : AppButtonStyle.clear,
        tone: on ? AppButtonTone.sage : AppButtonTone.neutral,
      ),
    ),
  );

  Widget _swatches(BuildContext context, TextTint current) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final tint in TextTint.values)
          _Swatch(
            key: NoteFormatBar.tintKeyOf(tint),
            tint: tint,
            color: NoteStyles.colorOf(tint) ?? context.colors.textPrimary,
            selected: tint == current,
            onTap: () {
              widget.controller.setTint(tint);
              setState(() => _panel = _Panel.none);
            },
          ),
      ],
    ),
  );

  Widget _sizes(TextSize current) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final size in TextSize.values)
          AppChip.choice(
            key: NoteFormatBar.sizeKeyOf(size),
            label: size.label,
            selected: size == current,
            style: AppChipStyle.neutral,
            onSelected: (_) {
              widget.controller.setSize(size);
              setState(() => _panel = _Panel.none);
            },
          ),
      ],
    ),
  );
}

/// A round colour swatch; the current one has a ring and a white check.
class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.tint,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final TextTint tint;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppTapTarget(
    child: Semantics(
      button: true,
      selected: selected,
      label: tint.label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: NoteFormatBar.swatchSize,
          height: NoteFormatBar.swatchSize,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: selected
                ? Border.all(
                    color: AppColors.sage300,
                    width: NoteFormatBar.swatchRingWidth,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : null,
          ),
          child: selected
              ? Icon(
                  AppIcons.check,
                  size: NoteFormatBar.checkSize,
                  color: context.colors.textPrimaryWhite,
                )
              : null,
        ),
      ),
    ),
  );
}
