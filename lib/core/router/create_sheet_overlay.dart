import 'package:flutter/material.dart';

import '../../features/create/presentation/widgets/create_sheet.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// The Create overlay inside the tab shell (screens 119 and 120): a scrim
/// over the tab content and the Create sheet pinned to its bottom edge, just
/// above the bottom nav. Place it in a [Stack] that covers the tab content
/// only, so the bar stays visible and tappable.
///
/// A tap on the scrim calls [onClose]. Opening fades the scrim in while the
/// sheet rises from behind the bar ([AppMotion.standard], ease-out);
/// closing plays it back in [AppMotion.fade]. The overlay leaves the tree
/// when closed.
class CreateSheetOverlay extends StatefulWidget {
  const CreateSheetOverlay({
    super.key,
    required this.open,
    required this.onClose,
  });

  final bool open;
  final VoidCallback onClose;

  /// Scrim over the tab content (screens: black at 30%).
  static final scrimColor = AppColors.black.withValues(alpha: 0.3);

  @override
  State<CreateSheetOverlay> createState() => _CreateSheetOverlayState();
}

class _CreateSheetOverlayState extends State<CreateSheetOverlay>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.curve,
    reverseCurve: AppMotion.curve.flipped,
  );

  late final _rise = Tween(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(_shown);

  @override
  void didUpdateWidget(CreateSheetOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open == widget.open) return;
    _controller
      ..duration = AppMotion.of(context, AppMotion.standard)
      ..reverseDuration = AppMotion.of(context, AppMotion.fade);
    widget.open ? _controller.forward() : _controller.reverse();
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isDismissed) {
      return const SizedBox.shrink(key: ValueKey('create-overlay-closed'));
    }
    return ClipRect(
      child: Stack(
        key: const ValueKey('create-overlay'),
        children: [
          Positioned.fill(
            child: FadeTransition(
              opacity: _shown,
              child: Semantics(
                button: true,
                label: 'Close create menu',
                child: GestureDetector(
                  key: const ValueKey('create-scrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: ColoredBox(color: CreateSheetOverlay.scrimColor),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SlideTransition(
              position: _rise,
              child: CreateSheet(onClose: widget.onClose),
            ),
          ),
        ],
      ),
    );
  }
}
