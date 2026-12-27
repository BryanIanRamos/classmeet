import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

/// The mountain behind the Summit Climb (D-49), from the Boss Fight Rive
/// file: sky, far ranges, the rock face, snow cap, camp ledges and summit
/// flag, with clouds, birds and blowing snow on an `Idle` loop.
///
/// The artboard is drawn for the game's route of [legs] legs: [width] ×
/// [height], the mountain's outline and ledges placed by the same sums as
/// the route the owls walk. It is stretched over the world ([Fit.fill]),
/// so a share of the width stays a share of the width and heights match.
/// A file without the artboard (an older export) draws [fallback].
///
/// With [animate] off (reduced motion) the scene stands still.
class SummitBackdropArt extends StatefulWidget {
  const SummitBackdropArt({
    super.key,
    required this.file,
    required this.fallback,
    this.animate = true,
  });

  final File file;
  final Widget fallback;
  final bool animate;

  static const artboard = 'Summit Mountain';

  /// The route the artboard is drawn for, and its size.
  static const legs = 4;
  static const width = 360.0;
  static const height = 1460.0;

  @override
  State<SummitBackdropArt> createState() => _SummitBackdropArtState();
}

class _SummitBackdropArtState extends State<SummitBackdropArt> {
  RiveWidgetController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = _create();
  }

  RiveWidgetController? _create() {
    final probe = widget.file.artboard(SummitBackdropArt.artboard);
    if (probe == null) return null;
    probe.dispose();
    return RiveWidgetController(
      widget.file,
      artboardSelector: ArtboardSelector.byName(SummitBackdropArt.artboard),
    )..active = widget.animate;
  }

  @override
  void didUpdateWidget(SummitBackdropArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file != oldWidget.file) {
      final old = _controller;
      _controller = _create();
      // The old one is still on screen until this frame is built.
      WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      return;
    }
    if (widget.animate != oldWidget.animate) {
      _controller?.active = widget.animate;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.fallback;
    return IgnorePointer(
      child: RiveWidget(controller: controller, fit: Fit.fill),
    );
  }
}
