import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../tool/figma/compose.dart';

Map<String, dynamic> _box(num x, num y, num w, num h) => {
  'x': x,
  'y': y,
  'width': w,
  'height': h,
};

Map<String, dynamic> _solid(double r, double g, double b) => {
  'type': 'SOLID',
  'color': {'r': r, 'g': g, 'b': b, 'a': 1.0},
};

Map<String, dynamic> _node(
  String id,
  String type, {
  List<Map<String, dynamic>> children = const [],
  Map<String, dynamic>? box,
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'name': 'n$id',
  'type': type,
  'absoluteBoundingBox': box ?? _box(0, 0, 10, 10),
  'children': children,
  ...extra,
};

void main() {
  group('parseArtRows', () {
    test('reads quoted fields and the MANUAL rows', () {
      final rows = parseArtRows(
        'asset,section,frames,node,logical_w,logical_h,method,target,notes\n'
        'a,home,8,1:2,10,10,REST,assets/a.png,plain\n'
        'b,study,"92, 119",3:4,10,10,MANUAL,assets/b.png,"hide ""6"" and more"\n',
      );
      expect(rows.map((r) => r.asset), ['a', 'b']);
      expect(rows[0].isManual, isFalse);
      final b = rows[1];
      expect([b.section, b.node, b.method], ['study', '3:4', 'MANUAL']);
      expect(b.notes, 'hide "6" and more');
      expect(b.inboxPath, 'design/inbox/art/b.png');
    });
  });

  group('planArt', () {
    test('keeps the art in paint order and leaves text and components', () {
      final card = _node(
        'card',
        'FRAME',
        box: _box(100, 200, 40, 20),
        extra: {
          'cornerRadius': 4,
          'fills': [_solid(1, 0, 0)],
          'strokes': [_solid(0, 0, 1)],
          'strokeWeight': 1,
        },
        children: [
          _node(
            'glow',
            'ELLIPSE',
            extra: {
              'effects': [
                {'type': 'LAYER_BLUR', 'radius': 20},
              ],
            },
          ),
          _node('owl', 'GROUP', box: _box(110, 190, 30, 40)),
          _node('hidden', 'GROUP', extra: {'visible': false}),
          _node('title', 'TEXT'),
          _node('button', 'INSTANCE'),
          // A plain frame with text and a sparkle: the sparkle stays.
          _node(
            'copy',
            'FRAME',
            children: [_node('label', 'TEXT'), _node('sparkle', 'VECTOR')],
          ),
        ],
      );
      final plan = planArt(card);
      expect(plan.problems, isEmpty);
      expect(plan.composable, isTrue);
      expect(plan.layers.map((l) => l.id), ['glow', 'owl', 'sparkle']);
      expect(plan.layers.map((l) => l.export), [
        ArtExport.blurred,
        ArtExport.box,
        ArtExport.box,
      ]);
      expect(plan.layers[1].box.x, 110);
      expect(plan.radius, 4);
      expect(plan.fills.single, (r: 255, g: 0, b: 0, a: 255));
      expect(plan.stroke, (r: 0, g: 0, b: 255, a: 255));
      expect(plan.strokeWeight, 1);
    });

    test('lists what it cannot reproduce', () {
      final card = _node(
        'card',
        'FRAME',
        extra: {
          'fills': [
            {'type': 'GRADIENT_LINEAR'},
          ],
        },
        children: [
          _node(
            'clipped',
            'FRAME',
            extra: {'clipsContent': true},
            children: [_node('t', 'TEXT'), _node('v', 'VECTOR')],
          ),
          _node('multiply', 'GROUP', extra: {'blendMode': 'MULTIPLY'}),
          _node(
            'shadowed',
            'GROUP',
            extra: {
              'effects': [
                {'type': 'DROP_SHADOW'},
              ],
            },
          ),
          _node('mask', 'VECTOR', extra: {'isMask': true}),
          _node('after-mask', 'VECTOR'),
        ],
      );
      final plan = planArt(card);
      expect(plan.composable, isFalse);
      expect(plan.problems, [
        '"nclipped" mixes text and art',
        '"nmultiply" blends with MULTIPLY',
        '"nshadowed" has a shadow or background blur',
        'mask "nmask" clips the layers after it',
        'card fill GRADIENT_LINEAR',
      ]);
      expect(plan.layers, isEmpty, reason: 'the mask stopped the walk');
    });

    test('without drops the named layers and keeps the rest of the plan', () {
      final card = _node(
        'card',
        'FRAME',
        box: _box(0, 0, 40, 20),
        extra: {
          'fills': [_solid(1, 1, 1)],
          'cornerRadius': 8,
        },
        children: [
          _node('art', 'GROUP'),
          _node('highlight', 'RECTANGLE'),
          _node('play', 'FRAME'),
        ],
      );
      final plan = planArt(card).without({'highlight', 'play', 'unknown'});
      expect(plan.layers.map((l) => l.id), ['art']);
      expect(plan.radius, 8);
      expect(plan.fills, hasLength(1));
      expect(plan.composable, isTrue);
    });
  });

  group('isBlank', () {
    test('is true only when no pixel is visible', () {
      final image = img.Image(width: 3, height: 2, numChannels: 4);
      expect(isBlank(image), isTrue);
      image.setPixelRgba(2, 1, 0, 0, 0, 1);
      expect(isBlank(image), isFalse);
    });
  });

  group('composeArt', () {
    img.Image solid(int w, int h, int r, int g, int b, [int a = 255]) =>
        img.Image(width: w, height: h, numChannels: 4)
          ..clear(img.ColorRgba8(r, g, b, a));

    ArtPlan plan({
      double radius = 0,
      Rgba? stroke,
      List<ArtLayer> layers = const [],
    }) => ArtPlan(
      box: const Box(100, 200, 10, 10),
      radius: radius,
      fills: const [(r: 255, g: 0, b: 0, a: 255)],
      stroke: stroke,
      strokeWeight: stroke == null ? 0 : 1,
      layers: layers,
      problems: const [],
    );

    List<num> rgba(img.Image image, int x, int y) {
      final p = image.getPixel(x, y);
      return [p.r, p.g, p.b, p.a];
    }

    test('stacks a layer at its box over the fill, clipped to the card', () {
      final art = composeArt(
        plan(
          layers: const [
            ArtLayer(
              id: 'a',
              name: 'a',
              box: Box(106, 206, 6, 6),
              export: ArtExport.box,
            ),
          ],
        ),
        {'a': solid(6, 6, 0, 0, 255)},
        scale: 1,
      );
      expect([art.width, art.height], [10, 10]);
      expect(rgba(art, 0, 0), [255, 0, 0, 255]);
      expect(rgba(art, 6, 6), [0, 0, 255, 255]);
      expect(rgba(art, 9, 9), [0, 0, 255, 255], reason: 'cut at the edge');
      expect(rgba(art, 5, 6), [255, 0, 0, 255]);
    });

    test('blends a translucent layer and centres a blurred one', () {
      final art = composeArt(
        plan(
          layers: const [
            // A 2×2 box whose blurred render is 4×4, centred on the box.
            ArtLayer(
              id: 'b',
              name: 'b',
              box: Box(103, 203, 2, 2),
              export: ArtExport.blurred,
            ),
          ],
        ),
        {'b': solid(4, 4, 0, 0, 255, 128)},
        scale: 1,
      );
      expect(rgba(art, 2, 2).take(3), [127, 0, 128]);
      expect(rgba(art, 5, 5).take(3), [127, 0, 128]);
      expect(rgba(art, 6, 6), [255, 0, 0, 255]);
      expect(rgba(art, 1, 1), [255, 0, 0, 255]);
    });

    test('draws the border inside and cuts the round corners', () {
      final art = composeArt(
        plan(radius: 3, stroke: (r: 0, g: 255, b: 0, a: 255)),
        const {},
        scale: 1,
      );
      expect(rgba(art, 0, 0)[3], 0, reason: 'outside the corner');
      expect(rgba(art, 5, 0), [0, 255, 0, 255], reason: 'top border');
      expect(rgba(art, 0, 5), [0, 255, 0, 255], reason: 'left border');
      expect(rgba(art, 5, 5), [255, 0, 0, 255], reason: 'the fill inside');
    });

    test('scales the card and layer positions', () {
      final art = composeArt(
        plan(
          layers: const [
            ArtLayer(
              id: 'a',
              name: 'a',
              box: Box(105, 205, 1, 1),
              export: ArtExport.box,
            ),
          ],
        ),
        {'a': solid(3, 3, 0, 0, 255)},
      );
      expect([art.width, art.height], [30, 30]);
      expect(rgba(art, 15, 15), [0, 0, 255, 255]);
      expect(rgba(art, 17, 17), [0, 0, 255, 255]);
      expect(rgba(art, 18, 18), [255, 0, 0, 255]);
    });
  });
}
