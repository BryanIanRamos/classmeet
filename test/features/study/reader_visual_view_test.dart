import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_visual_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'reader_test_helpers.dart';

MindMap _map(int children) => MindMap(
  materialId: 'm',
  root: MindMapNode(
    id: 'r',
    label: 'Root',
    children: [
      for (var i = 0; i < children; i++)
        MindMapNode(id: 'c$i', label: 'Child $i'),
    ],
  ),
);

void main() {
  group('Visual mode (88)', () {
    testWidgets('shows the mind map and its summary', (tester) async {
      await pumpHome(tester, location: Routes.reader('week-1', tab: 'visual'));
      expect(find.text('Mind Map'), findsOneWidget);
      expect(find.byKey(const ValueKey('mind-map-root')), findsOneWidget);
      expect(find.text('Computer'), findsOneWidget);
      for (final label in ['Input', 'Process', 'Output', 'Storage']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Input → Process → Output'), findsOneWidget);
      expect(
        find.text(
          'This diagram summarizes the core concepts from your reviewer.',
        ),
        findsOneWidget,
      );
      expect(find.byType(InteractiveViewer), findsOneWidget);
    });

    testWidgets('lays the children out as in frame 88', (tester) async {
      await pumpHome(tester, location: Routes.reader('week-1', tab: 'visual'));
      Rect at(String id) => tester.getRect(find.byKey(ValueKey(id)));
      final root = at('mind-map-root');
      final input = at('mind-map-node-input');
      final process = at('mind-map-node-process');
      final output = at('mind-map-node-output');
      final storage = at('mind-map-node-storage');
      // Input and Process above the root, Output and Storage below it.
      expect(input.bottom, lessThan(root.top));
      expect(process.bottom, lessThan(root.top));
      expect(output.top, greaterThan(root.bottom));
      expect(storage.top, greaterThan(root.bottom));
      expect(input.left, lessThan(process.left));
      expect(output.left, lessThan(storage.left));
      expect(input.top, process.top);
      expect(input.left, output.left);
    });

    testWidgets('a failed load shows a retryable error', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: Routes.reader('week-1', tab: 'visual'),
        overrides: [
          readerRepositoryProvider.overrideWithValue(
            TestReaderRepository(
              onMindMap: (id, base) async {
                calls++;
                if (calls == 1) throw const RepositoryException('no map');
                return base.fetchMindMap(id);
              },
            ),
          ),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      // The reader itself loaded: only the map failed.
      expect(find.text('Computer Basics'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mind-map-root')), findsOneWidget);
    });

    testWidgets('no overflow at 360 and 428', (tester) async {
      for (final size in const [Size(360, 800), Size(428, 926)]) {
        await pumpHome(
          tester,
          size: size,
          location: Routes.reader('week-1', tab: 'visual'),
        );
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  });

  group('MindMapLayout', () {
    const box = Size(394, 240);

    test('four children: two above, two below, the root centred', () {
      final layout = MindMapLayout.of(_map(4), box);
      expect(layout.size, box);
      expect(layout.root.center, box.center(Offset.zero));
      expect(layout.children, hasLength(4));
      final [a, b, c, d] = layout.children;
      expect(a.center.dy, b.center.dy);
      expect(c.center.dy, d.center.dy);
      expect(a.center.dy, lessThan(layout.root.top));
      expect(c.center.dy, greaterThan(layout.root.bottom));
      expect(b.center.dx - a.center.dx, MindMapLayout.maxSpacing);
      for (final r in layout.children) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(box.width));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(box.height));
      }
    });

    test('an odd count puts the extra child on top', () {
      final layout = MindMapLayout.of(_map(3), box);
      final tops = layout.children
          .where((r) => r.center.dy < layout.root.center.dy)
          .length;
      expect(tops, 2);
    });

    test('a lone root has no children', () {
      final layout = MindMapLayout.of(_map(0), box);
      expect(layout.children, isEmpty);
      expect(layout.size, box);
    });

    test('a row too long for the box makes the map wider', () {
      final layout = MindMapLayout.of(_map(10), box);
      expect(layout.size.width, greaterThan(box.width));
      final top = layout.children.take(5).toList();
      for (var i = 1; i < top.length; i++) {
        expect(
          top[i].left - top[i - 1].right,
          greaterThanOrEqualTo(MindMapLayout.nodeGap - 1e-9),
        );
      }
      expect(top.first.left, greaterThanOrEqualTo(0));
      expect(top.last.right, lessThanOrEqualTo(layout.size.width));
    });
  });
}
