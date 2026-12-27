import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/reader.dart';
import '../../application/reader_controller.dart';

/// The reader's Visual mode (frame 88): "Mind Map", the map of the material
/// in a card, and a card with its summary ("Input → Process → Output") and
/// caption.
///
/// Figma has the map as a picture; here it is drawn ([MindMapLayout]): the
/// root in the middle (Plume-500, white B3 Bold label), its children in a
/// row above and a row below (white, Plume-100 outline, Plume-500 B4 label),
/// joined to it by grey lines. The card is 240 high on Sky-50 (the design's #F5F8F9) and
/// can be pinched and dragged (InteractiveViewer); a map too wide for it
/// starts at its left edge and pans sideways.
///
/// Loading shows a loader; a failed load an [ErrorState] that loads it again.
///
/// Sizes (spec 88): "Mind Map" 12 in with 12 above and below, the map card
/// 240 high and radius 16, 24 below it the Sage-50 summary card (radius 16,
/// 16 inside; the B4 summary over the C1 grey caption, 4 apart).
class ReaderVisualView extends ConsumerWidget {
  const ReaderVisualView({super.key, required this.materialId});

  final String materialId;

  /// Height of the map card.
  static const mapHeight = 240.0;

  /// Space between the map card and the summary card.
  static const cardGap = AppSpacing.xl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = readerMindMapProvider(materialId);
    final map = ref.watch(provider);
    if (map.hasError && !map.isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    }
    final value = map.value;
    if (value == null) return const Center(child: AppLoader());
    final colors = context.colors;
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Semantics(
              header: true,
              child: Text(
                'Mind Map',
                style: AppTypography.s1.copyWith(color: colors.textPrimary),
              ),
            ),
          ),
          SizedBox(
            height: mapHeight,
            child: MindMapCard(map: value),
          ),
          if (value.summary.isNotEmpty || value.caption.isNotEmpty) ...[
            const SizedBox(height: cardGap),
            _SummaryCard(map: value),
          ],
        ],
      ),
    );
  }
}

/// Where the nodes of a mind map go in a box of a given size: the root at
/// the centre, the first half of its children (rounded up) in a row near the
/// top, the rest in a row near the bottom. Each row is centred, its nodes at
/// most [maxSpacing] apart and at least [nodeGap] apart; a row that needs
/// more room than the box makes the map wider ([size]).
final class MindMapLayout {
  MindMapLayout._(this.size, this.root, this.children);

  /// Lays out [map] in a box of [box] or, for many children, wider.
  factory MindMapLayout.of(MindMap map, Size box) {
    final kids = map.root.children;
    final top = (kids.length + 1) ~/ 2;
    final perRow = math.max(top, 1);
    final needed = perRow * nodeSize.width + (perRow + 1) * nodeGap;
    final width = math.max(box.width, needed);
    final size = Size(width, box.height);
    final center = size.center(Offset.zero);
    final root = Rect.fromCenter(
      center: center,
      width: rootSize.width,
      height: rootSize.height,
    );
    final topY = rowInset + nodeSize.height / 2;
    final bottomY = size.height - rowInset - nodeSize.height / 2;
    List<Rect> row(int count, double y) {
      if (count == 0) return const [];
      final room = width - nodeSize.width - 2 * nodeGap;
      final spacing = count == 1
          ? 0.0
          : math.min(maxSpacing, room / (count - 1));
      final first = center.dx - spacing * (count - 1) / 2;
      return [
        for (var i = 0; i < count; i++)
          Rect.fromCenter(
            center: Offset(first + spacing * i, y),
            width: nodeSize.width,
            height: nodeSize.height,
          ),
      ];
    }

    return MindMapLayout._(size, root, [
      ...row(top, topY),
      ...row(kids.length - top, bottomY),
    ]);
  }

  /// A child node.
  static const nodeSize = Size(104, 50);

  /// The root node.
  static const rootSize = Size(108, 50);

  /// Space above the top row and below the bottom row.
  static const rowInset = 13.0;

  /// Distance between the centres of two nodes in a row, at most.
  static const maxSpacing = 224.0;

  /// Space between two nodes, and between a node and the box edge, at least.
  static const nodeGap = AppSpacing.md;

  /// The whole map; wider than the box when a row does not fit.
  final Size size;
  final Rect root;

  /// The children's boxes, in the order of `MindMapNode.children`.
  final List<Rect> children;
}

/// The map card of Visual mode: [map] laid out by [MindMapLayout], pinch and
/// drag to look closer
/// (InteractiveViewer's default zoom, up to 2.5x).
class MindMapCard extends StatelessWidget {
  const MindMapCard({super.key, required this.map});

  final MindMap map;

  /// Corner radius of a node.
  static const nodeRadius = AppRadii.sm;

  /// Width of the lines between the root and its children.
  static const lineWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final labels = [for (final c in map.root.children) c.label].join(', ');
    return Semantics(
      label: 'Mind map: ${map.root.label}. $labels',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
        child: ColoredBox(
          color: AppColors.sky50,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final layout = MindMapLayout.of(map, constraints.biggest);
              return InteractiveViewer(
                constrained: false,
                child: SizedBox.fromSize(
                  size: layout.size,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _Lines(layout)),
                      ),
                      for (var i = 0; i < layout.children.length; i++)
                        Positioned.fromRect(
                          rect: layout.children[i],
                          child: _Node(
                            key: ValueKey(
                              'mind-map-node-${map.root.children[i].id}',
                            ),
                            label: map.root.children[i].label,
                          ),
                        ),
                      Positioned.fromRect(
                        rect: layout.root,
                        child: _Node(
                          key: const ValueKey('mind-map-root'),
                          label: map.root.label,
                          isRoot: true,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Lines from the root's centre to each child's; the nodes cover their ends.
class _Lines extends CustomPainter {
  _Lines(this.layout);

  final MindMapLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.grey400
      ..strokeWidth = MindMapCard.lineWidth
      ..style = PaintingStyle.stroke;
    for (final child in layout.children) {
      canvas.drawLine(layout.root.center, child.center, paint);
    }
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) =>
      oldDelegate.layout.size != layout.size ||
      oldDelegate.layout.children.length != layout.children.length;
}

class _Node extends StatelessWidget {
  const _Node({super.key, required this.label, this.isRoot = false});

  final String label;
  final bool isRoot;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isRoot ? AppColors.plume500 : AppColors.white,
        border: isRoot ? null : Border.all(color: AppColors.plume100),
        borderRadius: const BorderRadius.all(
          Radius.circular(MindMapCard.nodeRadius),
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: isRoot
                ? AppTypography.b3Bold.copyWith(color: AppColors.onFill)
                : AppTypography.b4.copyWith(color: AppColors.plume500),
          ),
        ),
      ),
    );
  }
}

/// "Input → Process → Output" over "This diagram summarizes…".
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.map});

  final MindMap map;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (map.summary.isNotEmpty)
              Text(
                map.summary,
                style: AppTypography.b4.copyWith(color: colors.textPrimary),
              ),
            if (map.caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Text(
                  map.caption,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
