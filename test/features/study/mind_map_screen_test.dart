import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/features/study/application/mind_map_providers.dart';
import 'package:classmeet/features/study/presentation/screens/mind_map_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_materials_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/mind_map_branch_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

final _osi = Routes.mindMap('osi-model-mind-map');
final _mindMaps = Routes.studyTool('mindMap');

const _layers = [
  ('07 · Application', 'Services an app uses'),
  ('06 · Presentation', 'Data format and encoding'),
  ('05 · Session', 'Manages a conversation'),
  ('04 · Transport', 'App-to-app delivery'),
  ('03 · Network', 'Routing between networks'),
  ('02 · Data link', 'Local delivery'),
  ('01 · Physical', 'Signals and bits'),
];

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<MindMapBranchRow>(
    find.byType(MindMapBranchRow),
  ))
    (row.title, row.caption),
];

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CS9 OSI Model', () {
    testWidgets('a CS8 row opens the map: card, seven layers, button', (
      tester,
    ) async {
      await pumpHome(tester, location: _mindMaps);
      await _tap(tester, 'OSI Model Mind Map${AppInfoRow.chevron}');
      expect(location(tester), _osi);
      expect(find.byType(MindMapScreen), findsOneWidget);
      for (final text in [
        'OSI Model Mind Map',
        'NETWORKING',
        'OSI Model',
        'Seven layers explain how information moves through a network.',
        'Back to mind maps',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        find.descendant(
          of: find.byType(AppStatusCard),
          matching: find.byIcon(AppIcons.bookOpen),
        ),
        findsOneWidget,
      );
      expect(_rows(tester), _layers);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: _osi);
      // Bar 48, content from 18: the card 126, 20 under it, rows 59, 7 apart.
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 126));
      final rows = find.byType(MindMapBranchRow);
      expect(rows, findsNWidgets(7));
      var top = card.bottom + 20;
      for (var i = 0; i < 7; i++) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, const Size(380, 59), reason: 'row $i');
        top = rect.bottom + 7;
      }
      // Title 1 + 7 under the row's top, 14 + 1 in from its side.
      final first = tester.getRect(rows.first);
      final title = tester.getRect(find.text('07 · Application'));
      expect(title.topLeft, first.topLeft + const Offset(15, 8));
      expect(
        tester.getRect(find.text('Services an app uses')).top,
        title.bottom + 3,
      );
    });

    testWidgets('rows: Grey-50 with a Grey-300 border, r16', (tester) async {
      await pumpHome(tester, location: _osi);
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(MindMapBranchRow).first,
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.grey50);
      expect((decoration.border! as Border).top.color, AppColors.grey300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(
        tester.widget<Text>(find.text('Services an app uses')).style!.color,
        AppColors.grey500,
      );
    });
  });

  group('other maps', () {
    testWidgets('Computer Basics: the week-1 map with captions', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.mindMap('week-1-mind-map'));
      expect(find.text('Computer Basics Mind Map'), findsOneWidget);
      expect(find.text('COMPUTER BASICS'), findsOneWidget);
      expect(find.text('Computer'), findsOneWidget);
      expect(_rows(tester), [
        for (final node in sampleMindMap.root.children)
          (node.label, node.caption),
      ]);
    });

    testWidgets('a map without a topic reads MIND MAP, no body', (
      tester,
    ) async {
      // A reviewer's map, made from its sections: no topic, no captions.
      await pumpHome(tester, location: Routes.mindMap('week-3'));
      expect(find.text(MindMapScreen.fallbackTopic), findsOneWidget);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.body, isNull);
      expect(_rows(tester), [('Computer hardware', null)]);
      expect(tester.takeException(), isNull);
    });

    test('mind-map materials route here', () {
      expect(
        Routes.mindMap('osi-model-mind-map'),
        '/study/mind-map/osi-model-mind-map',
      );
      expect(MaterialKind.mindMap.name, 'mindMap');
    });
  });

  group('navigation', () {
    testWidgets('Back to mind maps returns to the CS8 under it', (
      tester,
    ) async {
      await pumpHome(tester, location: _mindMaps);
      await _tap(tester, 'OSI Model Mind Map${AppInfoRow.chevron}');
      await _tap(tester, MindMapScreen.backLabel);
      expect(location(tester), _mindMaps);
      expect(find.byType(YourMaterialsScreen), findsOneWidget);
      // CS8 was pushed over Home: one more back is Home.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Back to mind maps opens CS8 when it is not under', (
      tester,
    ) async {
      await pumpHome(tester, location: _osi);
      await _tap(tester, MindMapScreen.backLabel);
      expect(location(tester), _mindMaps);
      expect(find.byType(MindMapScreen), findsNothing);
      // CS8 sits on the Study tab.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('the bar back returns to where it was opened', (tester) async {
      await pumpHome(tester, location: _osi);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);

      // A link opens it over the Study tab.
      router(tester).go(_osi);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });
  });

  group('states', () {
    testWidgets('a failed load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: _osi,
        overrides: [
          mindMapViewProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            return (
              material: StudyMaterial(
                id: id,
                title: 'OSI Model Mind Map',
                kind: MaterialKind.mindMap,
                source: MaterialSource.text,
                createdAt: evening,
              ),
              map: sampleOsiMindMap,
            );
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(MindMapScreen.fallbackTitle), findsOneWidget);
      expect(find.byType(MindMapBranchRow), findsNothing);
      await _tap(tester, 'Try again');
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(MindMapBranchRow), findsNWidgets(7));
    });

    testWidgets('error scenario and unknown maps show the error state', (
      tester,
    ) async {
      await pumpHome(tester, config: errorConfig, location: _osi);
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, MindMapScreen.backLabel);
      expect(location(tester), _mindMaps);
    });

    testWidgets('an unknown material shows the error state', (tester) async {
      await pumpHome(tester, location: Routes.mindMap('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
    });

    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('fits ${size.width.round()} wide with large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: _osi);
        expect(find.byType(MindMapBranchRow), findsNWidgets(7));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
