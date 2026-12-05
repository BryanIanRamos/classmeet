/// Text-free card art (task 1.8) composed from Figma without hand work.
///
/// The cards keep their text, buttons, chips and icons in their own layers
/// (TEXT nodes and component INSTANCEs). [planArt] keeps every other layer of
/// a card, in paint order, and [composeArt] stacks the layers' renders over
/// the card's fill and border at 3x. A card the plan cannot reproduce (a mask
/// at card level, a blend mode, a drop shadow, a clipping frame that mixes
/// text and art, a gradient card fill) lists its problems and stays on the
/// manual checklist (`design/inbox/art/README.md`).
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// One row of `design/illustrations.csv`.
final class ArtRow {
  const ArtRow({
    required this.asset,
    required this.section,
    required this.node,
    required this.method,
    required this.notes,
  });

  final String asset;
  final String section;
  final String node;
  final String method;
  final String notes;

  bool get isManual => method == 'MANUAL';

  /// Where the composed file goes, for the clerk to place (task 1.9).
  String get inboxPath => 'design/inbox/art/$asset.png';
}

/// The rows of [csv] (with its header line), quoted fields allowed.
List<ArtRow> parseArtRows(String csv) {
  final rows = <ArtRow>[];
  final lines = csv.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty);
  for (final line in lines.skip(1)) {
    final f = _csvFields(line);
    if (f.length < 7) continue;
    rows.add(
      ArtRow(
        asset: f[0],
        section: f[1],
        node: f[3],
        method: f[6],
        notes: f.length > 8 ? f[8] : '',
      ),
    );
  }
  return rows;
}

List<String> _csvFields(String line) {
  final fields = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (quoted) {
      if (c == '"' && i + 1 < line.length && line[i + 1] == '"') {
        field.write('"');
        i++;
      } else if (c == '"') {
        quoted = false;
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      fields.add(field.toString());
      field.clear();
    } else {
      field.write(c);
    }
  }
  fields.add(field.toString());
  return fields;
}

/// An axis-aligned box in Figma's absolute coordinates.
final class Box {
  const Box(this.x, this.y, this.width, this.height);

  factory Box.of(Map<String, dynamic> json) => Box(
    (json['x'] as num).toDouble(),
    (json['y'] as num).toDouble(),
    (json['width'] as num).toDouble(),
    (json['height'] as num).toDouble(),
  );

  final double x;
  final double y;
  final double width;
  final double height;

  double get centerX => x + width / 2;
  double get centerY => y + height / 2;
}

/// How a layer's render is exported and placed.
enum ArtExport {
  /// `use_absolute_bounds`: the image is exactly the layer's box.
  box,

  /// The default export, which grows by the layer's blur on every side: the
  /// image is centred on the layer's box.
  blurred,
}

/// One layer of card art to render and stack.
final class ArtLayer {
  const ArtLayer({
    required this.id,
    required this.name,
    required this.box,
    required this.export,
  });

  final String id;
  final String name;
  final Box box;
  final ArtExport export;
}

/// An RGBA colour, 0–255 per channel.
typedef Rgba = ({int r, int g, int b, int a});

/// What composing one card takes.
final class ArtPlan {
  const ArtPlan({
    required this.box,
    required this.radius,
    required this.fills,
    required this.stroke,
    required this.strokeWeight,
    required this.layers,
    required this.problems,
  });

  final Box box;
  final double radius;

  /// The card's solid fills, bottom first.
  final List<Rgba> fills;

  /// The border, drawn inside the card, or null.
  final Rgba? stroke;
  final double strokeWeight;

  final List<ArtLayer> layers;

  /// Why the card cannot be composed; empty when it can.
  final List<String> problems;

  bool get composable => problems.isEmpty;

  /// This plan without the layers in [ids]: art the app draws itself that is
  /// not a component in Figma (a sentence highlight, a play button).
  ArtPlan without(Set<String> ids) => ArtPlan(
    box: box,
    radius: radius,
    fills: fills,
    stroke: stroke,
    strokeWeight: strokeWeight,
    layers: [
      for (final layer in layers)
        if (!ids.contains(layer.id)) layer,
    ],
    problems: problems,
  );
}

/// Whether [image] has no visible pixel: Figma renders some masked groups
/// empty instead of failing.
bool isBlank(img.Image image) {
  for (final pixel in image) {
    if (pixel.a > 0) return false;
  }
  return true;
}

bool _visible(Map<String, dynamic> n) =>
    n['visible'] != false && ((n['opacity'] as num?) ?? 1) > 0;

List<Map<String, dynamic>> _children(Map<String, dynamic> n) =>
    ((n['children'] as List?) ?? const []).cast<Map<String, dynamic>>();

List<Map<String, dynamic>> _visibleList(Object? list) =>
    ((list as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .where((p) => p['visible'] != false)
        .toList();

/// Text or a component (Button, Chip, `li:*` icon): drawn by Flutter.
bool _isUi(Map<String, dynamic> n) =>
    n['type'] == 'TEXT' || n['type'] == 'INSTANCE';

bool _containsUi(Map<String, dynamic> n) =>
    _isUi(n) || _children(n).any((c) => _visible(c) && _containsUi(c));

Rgba _rgba(Map<String, dynamic> paint) {
  final c = (paint['color'] as Map).cast<String, num>();
  final alpha = (c['a'] ?? 1) * ((paint['opacity'] as num?) ?? 1);
  int byte(num v) => (v * 255).round().clamp(0, 255);
  return (r: byte(c['r']!), g: byte(c['g']!), b: byte(c['b']!), a: byte(alpha));
}

/// The art layers of [card] (a node from the cached file JSON) and how to
/// draw its background.
ArtPlan planArt(Map<String, dynamic> card) {
  final problems = <String>[];
  final layers = <ArtLayer>[];

  void visit(Map<String, dynamic> node) {
    for (final child in _children(node).where(_visible)) {
      final name = '${child['name']}';
      if (child['isMask'] == true) {
        problems.add('mask "$name" clips the layers after it');
        return;
      }
      if (_isUi(child)) continue;
      final blend = child['blendMode'] ?? 'PASS_THROUGH';
      if (blend != 'PASS_THROUGH' && blend != 'NORMAL') {
        problems.add('"$name" blends with $blend');
        continue;
      }
      if (_containsUi(child)) {
        final isGroup = child['type'] == 'GROUP';
        final plainFrame =
            child['type'] == 'FRAME' &&
            _visibleList(child['fills']).isEmpty &&
            _visibleList(child['strokes']).isEmpty &&
            _visibleList(child['effects']).isEmpty &&
            child['clipsContent'] != true &&
            ((child['opacity'] as num?) ?? 1) == 1;
        if ((isGroup || plainFrame) && blend == 'PASS_THROUGH') {
          visit(child);
        } else {
          problems.add('"$name" mixes text and art');
        }
        continue;
      }
      final effects = _visibleList(child['effects']);
      if (effects.any((e) => e['type'] != 'LAYER_BLUR')) {
        problems.add('"$name" has a shadow or background blur');
        continue;
      }
      layers.add(
        ArtLayer(
          id: '${child['id']}',
          name: name,
          box: Box.of(child['absoluteBoundingBox'] as Map<String, dynamic>),
          export: effects.isEmpty ? ArtExport.box : ArtExport.blurred,
        ),
      );
    }
  }

  visit(card);

  final fills = <Rgba>[];
  for (final paint in _visibleList(card['fills'])) {
    if (paint['type'] == 'SOLID') {
      fills.add(_rgba(paint));
    } else {
      problems.add('card fill ${paint['type']}');
    }
  }
  final strokes = _visibleList(card['strokes']);
  Rgba? stroke;
  if (strokes.length == 1 && strokes.single['type'] == 'SOLID') {
    stroke = _rgba(strokes.single);
  } else if (strokes.isNotEmpty) {
    problems.add('card border is not one solid colour');
  }
  final corners = (card['rectangleCornerRadii'] as List?)?.cast<num>();
  if (corners != null && corners.toSet().length > 1) {
    problems.add('card corners differ: $corners');
  }

  return ArtPlan(
    box: Box.of(card['absoluteBoundingBox'] as Map<String, dynamic>),
    radius: ((card['cornerRadius'] as num?) ?? corners?.first ?? 0).toDouble(),
    fills: fills,
    stroke: stroke,
    strokeWeight: ((card['strokeWeight'] as num?) ?? 0).toDouble(),
    layers: layers,
    problems: problems,
  );
}

/// Stacks [renders] (layer id → decoded image at [scale]) over the card's
/// fills, then draws its border inside and cuts its round corners.
img.Image composeArt(
  ArtPlan plan,
  Map<String, img.Image> renders, {
  int scale = 3,
}) {
  final width = (plan.box.width * scale).round();
  final height = (plan.box.height * scale).round();
  final canvas = img.Image(width: width, height: height, numChannels: 4);
  for (final fill in plan.fills) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        _blend(canvas, x, y, fill.r, fill.g, fill.b, fill.a / 255);
      }
    }
  }
  for (final layer in plan.layers) {
    final render = renders[layer.id];
    if (render == null) throw StateError('no render for ${layer.id}');
    final double left;
    final double top;
    switch (layer.export) {
      case ArtExport.box:
        left = (layer.box.x - plan.box.x) * scale;
        top = (layer.box.y - plan.box.y) * scale;
      case ArtExport.blurred:
        left = (layer.box.centerX - plan.box.x) * scale - render.width / 2;
        top = (layer.box.centerY - plan.box.y) * scale - render.height / 2;
    }
    _stack(canvas, render, left.round(), top.round());
  }
  final radius = plan.radius * scale;
  final border = plan.strokeWeight * scale;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      // Distance inside the rounded card from this pixel's centre.
      final inside = -_roundedRectDistance(
        x + 0.5,
        y + 0.5,
        width.toDouble(),
        height.toDouble(),
        radius,
      );
      if (plan.stroke case final s? when border > 0) {
        final cover = (border + 0.5 - inside).clamp(0.0, 1.0);
        if (cover > 0) _blend(canvas, x, y, s.r, s.g, s.b, cover * s.a / 255);
      }
      final keep = (inside + 0.5).clamp(0.0, 1.0);
      if (keep < 1) {
        final p = canvas.getPixel(x, y);
        canvas.setPixelRgba(x, y, p.r, p.g, p.b, (p.a * keep).round());
      }
    }
  }
  return canvas;
}

/// Signed distance from (px, py) to the edge of a w×h rectangle with corner
/// radius r: negative inside.
double _roundedRectDistance(
  double px,
  double py,
  double w,
  double h,
  double r,
) {
  final qx = (px - w / 2).abs() - (w / 2 - r);
  final qy = (py - h / 2).abs() - (h / 2 - r);
  final outside = math.sqrt(
    math.pow(math.max(qx, 0), 2) + math.pow(math.max(qy, 0), 2),
  );
  return outside + math.min(math.max(qx, qy), 0) - r;
}

/// Source-over of [src] at (left, top), clipped to [dst].
void _stack(img.Image dst, img.Image src, int left, int top) {
  final x0 = math.max(0, left);
  final y0 = math.max(0, top);
  final x1 = math.min(dst.width, left + src.width);
  final y1 = math.min(dst.height, top + src.height);
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final p = src.getPixel(x - left, y - top);
      final a = p.aNormalized.toDouble();
      if (a <= 0) continue;
      _blend(dst, x, y, p.r.toInt(), p.g.toInt(), p.b.toInt(), a);
    }
  }
}

/// Source-over of one straight-alpha colour onto [dst] at (x, y).
void _blend(img.Image dst, int x, int y, int r, int g, int b, double a) {
  final d = dst.getPixel(x, y);
  final da = d.aNormalized.toDouble();
  final outA = a + da * (1 - a);
  if (outA <= 0) return;
  int mix(num s, num t) =>
      ((s * a + t * da * (1 - a)) / outA).round().clamp(0, 255);
  dst.setPixelRgba(
    x,
    y,
    mix(r, d.r),
    mix(g, d.g),
    mix(b, d.b),
    (outA * 255).round(),
  );
}

/// Reads a PNG render from disk.
img.Image readPng(String path) {
  final image = img.decodePng(File(path).readAsBytesSync());
  if (image == null) throw StateError('not a PNG: $path');
  // Straight RGBA, 8 bits, so pixels read and blend the same everywhere.
  return image.convert(format: img.Format.uint8, numChannels: 4);
}

/// Writes [image] as a PNG at [path], creating its folder.
void writePng(img.Image image, String path) {
  final file = File(path)..parent.createSync(recursive: true);
  file.writeAsBytesSync(img.encodePng(image));
}
