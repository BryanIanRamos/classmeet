import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/inputs/app_dropdown.dart';
import '../../../../data/models/study_class.dart';

/// The "Save to" field of Add reviewer (frame 86): the chosen class on a
/// Sage-50 card (radius 16, padding 16, 72 high) with a 40 Sage-100 tile
/// holding a Sage library icon, the class title (S1) and a Plume
/// chevrons-up-down at the end. Tapping it opens the DS dropdown menu
/// ([AppDropdownMenu]) of the student's classes under the field (above it when
/// there is no room), with a check at the chosen one.
///
/// A feature widget because [AppDropdown]'s field is a white, outlined 48 box:
/// frame 86 draws this card instead. It opens the same menu panel the same
/// way. The menu is not designed for this card (provisional). [loading] draws
/// the card disabled, "Loading classes…" with a loader in place of the
/// chevrons; a null [onChanged] makes it static.
class AddReviewerSavePicker extends StatefulWidget {
  const AddReviewerSavePicker({
    super.key,
    required this.classes,
    required this.selectedId,
    required this.onChanged,
    this.loading = false,
  });

  /// The icon tile and the glyph in it.
  static const tileSize = 40.0;
  static const iconSize = 24.0;

  final List<StudyClass> classes;

  /// The chosen class; the first one when null or unknown.
  final String? selectedId;
  final ValueChanged<String>? onChanged;
  final bool loading;

  static const loadingLabel = 'Loading classes…';

  @override
  State<AddReviewerSavePicker> createState() => _AddReviewerSavePickerState();
}

class _AddReviewerSavePickerState extends State<AddReviewerSavePicker> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _cardKey = GlobalKey();
  double _width = 0;
  bool _flip = false;

  bool get _enabled =>
      !widget.loading && widget.onChanged != null && widget.classes.isNotEmpty;

  StudyClass? get _selected {
    for (final c in widget.classes) {
      if (c.id == widget.selectedId) return c;
    }
    return widget.classes.firstOrNull;
  }

  @override
  void didUpdateWidget(AddReviewerSavePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _portal.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _portal.isShowing) _portal.hide();
      });
    }
  }

  void _toggle() {
    if (_portal.isShowing) {
      _portal.hide();
      return;
    }
    final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject();
    if (box != null && box.hasSize && overlay is RenderBox) {
      _width = box.size.width;
      final top = box.localToGlobal(Offset.zero, ancestor: overlay).dy;
      final below = overlay.size.height - top - box.size.height;
      final needed = math.min(
        AppDropdown.menuMaxHeight,
        widget.classes.length *
                (AppDropdownMenu.rowHeight + AppDropdownMenu.rowGap) +
            AppDropdownMenu.rowGap,
      );
      _flip = below < needed + AppDropdown.menuOffset && top > below;
    }
    _portal.show();
  }

  void _select(String classId) {
    _portal.hide();
    widget.onChanged?.call(classId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = _selected;
    final title = widget.loading
        ? AddReviewerSavePicker.loadingLabel
        : selected?.title ?? '';
    final card = AppCard(
      key: _cardKey,
      color: AppColors.sage50,
      pressedColor: AppColors.sage100,
      borderColor: null,
      onTap: _enabled ? _toggle : null,
      child: Row(
        children: [
          Container(
            width: AddReviewerSavePicker.tileSize,
            height: AddReviewerSavePicker.tileSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.xs)),
            ),
            child: Icon(
              AppIcons.libraryBig,
              size: AddReviewerSavePicker.iconSize,
              color: colors.iconSecondaryAccent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              title,
              key: const ValueKey('save-to-title'),
              // A long class name wraps on a narrow screen (the card grows).
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.s1.copyWith(
                color: widget.loading ? colors.textGrey : colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          if (widget.loading)
            const AppLoader(size: AppLoaderSize.tiny)
          else
            Icon(
              AppIcons.chevronsUpDown,
              size: AddReviewerSavePicker.iconSize,
              color: colors.iconAccent,
            ),
        ],
      ),
    );
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _buildMenu,
      child: CompositedTransformTarget(link: _link, child: card),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _portal.hide,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: _flip ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor: _flip ? Alignment.bottomLeft : Alignment.topLeft,
          offset: Offset(
            0,
            _flip ? -AppDropdown.menuOffset : AppDropdown.menuOffset,
          ),
          child: SizedBox(
            width: _width,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: AppDropdown.menuMaxHeight,
              ),
              child: AppDropdownMenu<String>(
                items: [
                  for (final c in widget.classes)
                    AppDropdownItem<String>(value: c.id, label: c.title),
                ],
                value: _selected?.id,
                onSelected: _select,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
