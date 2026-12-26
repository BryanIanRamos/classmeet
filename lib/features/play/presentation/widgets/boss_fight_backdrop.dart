import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

import '../../application/boss_fight_adventure.dart';

/// The animated scene behind a fight: an artboard of the Boss Fight Rive
/// file, one for each enemy and one for the 1v1.
///
/// Each artboard is 800 × 440 with its ground at [groundAt], the same share
/// as the arena's ground, so the fighters stand on its grass, stone or
/// boards. Its default state machine loops an `Idle` timeline.
enum BossFightBackdrop {
  /// Fib Bot: a sunny meadow, clouds drifting.
  meadow('Backdrop Meadow'),

  /// Muddle Imp: a misty marsh at dusk, fireflies.
  marsh('Backdrop Marsh'),

  /// Blank Golem: a rocky quarry, dust and a gliding bird.
  quarry('Backdrop Quarry'),

  /// Exam Warden, the boss: a night hall, a clock tower and torches.
  hall('Backdrop Hall'),

  /// Quiz Battle 1v1: a quiz-show stage, spotlights and a crowd.
  stage('Backdrop Stage');

  const BossFightBackdrop(this.artboard);

  final String artboard;

  /// Where the ground starts, as a share of the artboard from the top.
  static const groundAt = 0.72;

  /// The scene for a fight with [enemy], or the stage for a 1v1 (null).
  static BossFightBackdrop of(BossFightEnemy? enemy) => switch (enemy) {
    null => stage,
    BossFightEnemy.fibSprite => meadow,
    BossFightEnemy.muddleImp => marsh,
    BossFightEnemy.blankGolem => quarry,
    BossFightEnemy.examWarden => hall,
  };
}

/// Draws [backdrop] from [file], covering the arena with its ground at the
/// bottom. A file without that artboard (an older export) draws [fallback]
/// instead.
///
/// With [animate] off (reduced motion) the scene stands still.
class BossFightBackdropArt extends StatefulWidget {
  const BossFightBackdropArt({
    super.key,
    required this.file,
    required this.backdrop,
    required this.fallback,
    this.animate = true,
  });

  final File file;
  final BossFightBackdrop backdrop;
  final Widget fallback;
  final bool animate;

  @override
  State<BossFightBackdropArt> createState() => _BossFightBackdropArtState();
}

class _BossFightBackdropArtState extends State<BossFightBackdropArt> {
  RiveWidgetController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = _create();
  }

  RiveWidgetController? _create() {
    final name = widget.backdrop.artboard;
    final probe = widget.file.artboard(name);
    if (probe == null) return null;
    probe.dispose();
    return RiveWidgetController(
      widget.file,
      artboardSelector: ArtboardSelector.byName(name),
    )..active = widget.animate;
  }

  @override
  void didUpdateWidget(BossFightBackdropArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file != oldWidget.file ||
        widget.backdrop != oldWidget.backdrop) {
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
      child: RepaintBoundary(
        child: RiveWidget(
          controller: controller,
          fit: Fit.cover,
          alignment: Alignment.bottomCenter,
        ),
      ),
    );
  }
}
