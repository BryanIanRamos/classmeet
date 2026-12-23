import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Grows the touch target and the accessibility rect of [child] to at least
/// [minSize] (48 × 48, Android's minimum), centred on it, without changing
/// its layout or its paint (task 13.3).
///
/// A tap in the grown margin goes to the child at the nearest point of its
/// own box, so the child's own gesture handles it. A tap only reaches the
/// margin while it is inside the parent, and where two grown targets meet
/// the one painted later takes it.
///
/// The child's semantics merge into one node with the grown rect, labelled
/// by the child's text: use it around a single control (a chip, a small
/// button, a checkbox with its label), never around several.
class AppTapTarget extends SingleChildRenderObjectWidget {
  const AppTapTarget({
    super.key,
    this.minSize = const Size.square(kMinInteractiveDimension),
    required Widget super.child,
  });

  final Size minSize;

  @override
  RenderAppTapTarget createRenderObject(BuildContext context) =>
      RenderAppTapTarget(minSize);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderAppTapTarget renderObject,
  ) => renderObject.minSize = minSize;
}

/// The render object of [AppTapTarget]; public for tests.
class RenderAppTapTarget extends RenderProxyBox {
  RenderAppTapTarget(this._minSize);

  Size _minSize;

  Size get minSize => _minSize;

  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
    markNeedsSemanticsUpdate();
  }

  /// The grown target, in this box's coordinates.
  Rect get target {
    final dx = math.max(0.0, (_minSize.width - size.width) / 2);
    final dy = math.max(0.0, (_minSize.height - size.height) / 2);
    return Rect.fromLTRB(-dx, -dy, size.width + dx, size.height + dy);
  }

  @override
  Rect get semanticBounds => target;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!target.contains(position)) return false;
    // A point in the margin reaches the child at the nearest point inside.
    final inside = Offset(
      position.dx.clamp(0.0, math.max(0.0, size.width - _edge)),
      position.dy.clamp(0.0, math.max(0.0, size.height - _edge)),
    );
    if (hitTestChildren(result, position: inside)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  /// Keeps a clamped point inside the box (whose right and bottom edges are
  /// outside it).
  static const _edge = 0.01;
}
