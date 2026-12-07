import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/router/app_bottom_nav.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/create.dart';
import '../../../profile/application/profile_providers.dart';
import 'create_tool_route.dart';
import 'create_tool_row.dart';

/// The body of the "+" Create overlay (frames 119 and 120): "Create something"
/// with the talon balance, then a row per tool with its talon cost.
///
/// The panel is [AppSheet] without its grabber (119 has none): the header sits
/// 28 under the top edge, the rows 12 apart, and about 40 of white show under
/// the last row before the bottom nav. The header row holds the title (B2) and
/// the "24 talons" badge (Talon-100, Talon-900 label), which is hidden while
/// the wallet loads or fails. The sheet sits above the nav, which takes the
/// bottom inset, and never reaches into the status bar: when the screen is too
/// short the content scrolls inside the panel, header included (the shared
/// panel keeps only its own title row fixed).
///
/// A tap on a row calls [onClose] and then opens the tool: Quizzes the quiz
/// wizard, every other tool its own page, or "coming soon" until it is
/// built (GAP-14, see [createToolRoute]). The sheet stays on screen while the overlay fades out,
/// so after the first tap it ignores the rest and a double tap opens one page.
///
/// Frame 120 is a variant of 119 without the white panel and is not built.
class CreateSheet extends ConsumerStatefulWidget {
  const CreateSheet({super.key, required this.onClose});

  /// Closes the overlay; called before the tool's page opens.
  final VoidCallback onClose;

  /// Space between the title and the badge (spec 119, "Frame 26": gap 10).
  static const headerGap = 10.0;

  /// Space between the rows (spec 119, "Frame 1245": gap 12).
  static const rowGap = AppSpacing.sm;

  /// Space under the last row. The frame shows 40 down to the bottom nav:
  /// "Frame 1245" pads 16, 16 more to the "Spacer", and 8 of that spacer
  /// show above the bar. [AppSheet] already pads its bottom by 12.
  static const bottomSpace =
      AppSpacing.md + AppSpacing.md + AppSpacing.xs - AppSheet.padding;

  /// The sheet's title.
  static const title = 'Create something';

  @override
  ConsumerState<CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends ConsumerState<CreateSheet> {
  /// Set by the first tap: the sheet outlives its own closing by the length of
  /// the overlay's fade, and a second tap must not open a second page.
  bool _leaving = false;

  void _open(CreateTool tool) {
    if (_leaving) return;
    _leaving = true;
    widget.onClose();
    unawaited(context.push<void>(createToolRoute(tool)));
  }

  /// The tallest the sheet may be. The overlay pins the sheet to the bottom
  /// with a `Positioned` that bounds its width only, so the height arrives
  /// open; the sheet then takes the room above the bottom nav, less the status
  /// bar, and scrolls what does not fit. A parent that does bound the height
  /// (an `Align` in a filled `Positioned`) is used as it is.
  ///
  /// The nav is its item row, stroke and gap plus the larger of the system
  /// inset and the home-indicator area ([AppBottomNav]). The inset is read
  /// from the view: the shell removes it from this subtree's [MediaQuery].
  static double _maxHeight(BuildContext context, BoxConstraints constraints) {
    final double room;
    if (constraints.hasBoundedHeight) {
      room = constraints.maxHeight;
    } else {
      final view = View.of(context);
      final inset = view.viewPadding.bottom / view.devicePixelRatio;
      final nav =
          AppBottomNav.borderWidth +
          AppBottomNav.itemHeight +
          AppBottomNav.indicatorGap +
          math.max(inset, AppBottomNav.indicatorArea);
      room = MediaQuery.sizeOf(context).height - nav;
    }
    return math.max(0, room - MediaQuery.paddingOf(context).top);
  }

  @override
  Widget build(BuildContext context) {
    final talons = ref.watch(walletProvider).value?.talons;
    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: _maxHeight(context, constraints),
          ),
          child: AppSheet(
            showGrabber: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetHeader(talons: talons),
                const SizedBox(height: AppSheet.contentGap),
                for (final tool in CreateTool.values) ...[
                  if (tool.index > 0)
                    const SizedBox(height: CreateSheet.rowGap),
                  CreateToolRow(
                    key: ValueKey('create-tool-${tool.name}'),
                    tool: tool,
                    onTap: () => _open(tool),
                  ),
                ],
                const SizedBox(height: CreateSheet.bottomSpace),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Create something" and the talon badge (spec 119, "Frame 26").
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.talons});

  /// The talon balance; null hides the badge.
  final int? talons;

  @override
  Widget build(BuildContext context) {
    final balance = talons;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              CreateSheet.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.b2.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ),
        if (balance != null) ...[
          const SizedBox(width: CreateSheet.headerGap),
          AppBadge(
            key: const ValueKey('create-sheet-balance'),
            label: countNoun(balance, 'talon'),
            tone: AppBadgeTone.warning,
          ),
        ],
      ],
    );
  }
}
