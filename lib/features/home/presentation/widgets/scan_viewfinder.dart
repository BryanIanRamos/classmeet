import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The viewfinder panel on Scan class QR (CS1): the scan-QR glyph at 144
/// over "VIEWFINDER" and "Ready to scan", centred on a dark panel.
///
/// On a phone the [camera] preview takes the glyph's place (10.4): the full
/// width of the panel by 144, radius 12, so the panel keeps its size and
/// lines (INC-102).
///
/// The panel is drawn #0E3F47 with #D6F0EB text, neither in the palette
/// (INC-58): Plume-500 and Sage-100 stand in. Padding 14/12, 3 between the
/// lines, radius 16; 214 tall at 428.
///
/// The glyph is drawn with its 1.5 stroke kept at 144 (Figma does not scale
/// strokes), which an icon font cannot do (Lucide's scan-qr-code at 144 has
/// a 12 stroke): [ScanQrGlyph] paints it (INC-84).
class ScanViewfinder extends StatelessWidget {
  const ScanViewfinder({super.key, this.status = readyLabel, this.camera});

  /// The line under "VIEWFINDER".
  final String status;

  /// The live camera preview, in place of the glyph; null draws the glyph.
  final Widget? camera;

  static const title = 'VIEWFINDER';
  static const readyLabel = 'Ready to scan';
  static const cameraLabel = 'Camera viewfinder';
  static const glyphSize = 144.0;
  static const _gap = 3.0;
  static const _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: AppSpacing.sm,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: AppColors.plume500,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        children: [
          if (camera case final camera?)
            SizedBox(
              width: double.infinity,
              height: glyphSize,
              child: Semantics(
                label: cameraLabel,
                image: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: camera,
                ),
              ),
            )
          else
            const ScanQrGlyph(size: glyphSize, color: AppColors.sage100),
          const SizedBox(height: _gap),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.s2.copyWith(color: colors.textPrimaryWhite),
          ),
          const SizedBox(height: _gap),
          Text(
            status,
            textAlign: TextAlign.center,
            style: AppTypography.c1.copyWith(color: AppColors.sage100),
          ),
        ],
      ),
    );
  }
}

/// CS1's scan-QR glyph: four corner brackets round three finder squares and
/// a few modules, on a 24 grid scaled to [size], with a [strokeWidth] that
/// does not scale.
class ScanQrGlyph extends StatelessWidget {
  const ScanQrGlyph({
    super.key,
    required this.size,
    required this.color,
    this.strokeWidth = defaultStrokeWidth,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  static const defaultStrokeWidth = 1.5;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _ScanQrPainter(color, strokeWidth)),
  );
}

class _ScanQrPainter extends CustomPainter {
  const _ScanQrPainter(this.color, this.strokeWidth);

  final Color color;
  final double strokeWidth;

  /// Polylines on the 24 grid, measured on the CS1 reference: the corner
  /// brackets (3 to 21, arms of 3) and the short lines.
  static const _lines = <List<(double, double)>>[
    [(3, 6), (3, 3), (6, 3)],
    [(18, 3), (21, 3), (21, 6)],
    [(21, 18), (21, 21), (18, 21)],
    [(6, 21), (3, 21), (3, 18)],
    [(6, 12), (9, 12)],
    [(15, 12), (15, 15)],
    [(12, 18), (15, 18)],
  ];

  /// The finder squares, 3 wide.
  static const _squares = <(double, double)>[(6, 6), (15, 6), (6, 15)];

  /// Single modules, drawn as round dots of the stroke's width.
  static const _dots = <(double, double)>[
    (12, 6),
    (12, 9),
    (12, 12),
    (12, 15),
    (18, 12),
    (18, 15),
    (18, 18),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    Offset at((double, double) p) => Offset(p.$1 * unit, p.$2 * unit);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.miter;
    for (final line in _lines) {
      final path = Path()..moveTo(at(line.first).dx, at(line.first).dy);
      for (final p in line.skip(1)) {
        path.lineTo(at(p).dx, at(p).dy);
      }
      canvas.drawPath(path, stroke);
    }
    for (final square in _squares) {
      canvas.drawRect(at(square) & Size.square(3 * unit), stroke);
    }
    final dot = Paint()..color = color;
    for (final p in _dots) {
      canvas.drawCircle(at(p), strokeWidth / 2, dot);
    }
  }

  @override
  bool shouldRepaint(_ScanQrPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}
