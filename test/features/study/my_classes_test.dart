import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_review_center_repository.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/application/classes_providers.dart';
import 'package:classmeet/features/study/presentation/widgets/classes_filter_bar.dart';
import 'package:classmeet/features/study/presentation/widgets/classes_header.dart';
import 'package:classmeet/features/study/presentation/widgets/classes_row.dart';
import 'package:classmeet/features/study/presentation/widgets/my_classes_tab.dart';
import 'package:classmeet/features/study/presentation/widgets/review_center_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'classes_test_helpers.dart';

const _ite13 = 'ITE13 - Introduction to Computing';
const _csc126 = 'CSC126 - Visual Computing Fundamentals';
const _it111 = 'IT111 - Computer Human Interaction';

final _rows = find.byType(ClassesRow);
final _chipAll = find.byKey(ClassesFilterBar.chipKey(ClassesFilter.all));
final _chipUpdates = find.byKey(
  ClassesFilterBar.chipKey(ClassesFilter.newUpdates),
);

Finder _row(String id) => find.byKey(ValueKey('classes-row-$id'));

/// The classes the tab lists, top to bottom.
List<String> _listedIds(WidgetTester tester) => [
  for (final row in tester.widgetList<ClassesRow>(_rows)) row.studyClass.id,
];

/// The fill of a filter chip.
Color? _chipFill(WidgetTester tester, Finder chip) {
  final box = tester.widget<Container>(
    find.descendant(of: chip, matching: find.byType(Container)),
  );
  return (box.decoration as BoxDecoration?)?.color;
}

/// The fill of a row's icon tile.
Color? _tileFill(WidgetTester tester, String id) {
  final tile = find.descendant(
    of: _row(id),
    matching: find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.constraints?.maxWidth == ClassesRow.slot &&
          w.decoration is BoxDecoration,
    ),
  );
  return ((tester.widget<Container>(tile)).decoration as BoxDecoration).color;
}

/// Whether any text [text] on screen had to be cut: false means every one fits
/// its line.
bool _cut(WidgetTester tester, String text) => tester
    .renderObjectList<RenderParagraph>(find.text(text))
    .any((paragraph) => paragraph.didExceedMaxLines);

/// A class with the given number of updates.
StudyClass _class(String id, {int updates = 0, String? title}) => StudyClass(
  id: id,
  code: id.toUpperCase(),
  title: title ?? 'Course $id',
  teacher: 'Prof. $id',
  newUpdates: updates,
);

ScriptedClasses _classes(List<StudyClass> list) =>
    ScriptedClasses(onFetchClasses: () async => list);

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('default', () {
    testWidgets('shows the header, the chips and the three classes', (
      tester,
    ) async {
      await pumpStudy(tester);
      expect(find.text('My Classes'), findsOneWidget);
      expect(find.text('Your classes and coursework'), findsOneWidget);
      expect(find.text('Join class'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('New updates (1)'), findsOneWidget);

      expect(find.text(_ite13), findsOneWidget);
      expect(find.text('Prof. Rhea Santos'), findsOneWidget);
      expect(find.text(_csc126), findsOneWidget);
      expect(find.text('Prof. Joshua Bete'), findsOneWidget);
      expect(find.text(_it111), findsOneWidget);
      expect(find.text('Prof. Ara Matias'), findsOneWidget);
      expect(find.text("You're all caught up"), findsNWidgets(2));
      expect(find.text('2 new updates'), findsOneWidget);
      expect(find.byKey(const ValueKey('class-new-dot')), findsOneWidget);
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('lays out as the design does at 428', (tester) async {
      await pumpStudy(tester);
      final header = tester.getRect(find.byType(ClassesHeader));
      final bar = tester.getRect(find.byType(ClassesFilterBar));
      final first = tester.getRect(_rows.at(0));
      final second = tester.getRect(_rows.at(1));

      // Padding 16, a 48 high title row and chip bar, 100 high rows, gap 16.
      expect(header.left, 16);
      expect(header.top, 16);
      expect(header.height, 48);
      expect(bar.top, header.bottom + 16);
      expect(bar.height, 48);
      expect(first.top, bar.bottom + 16);
      expect(first.size, const Size(428 - 32, 100));
      expect(second.top, first.bottom + 16);

      // The chips are two halves with a 10 gap, 32 high.
      final all = tester.getRect(_chipAll);
      final updates = tester.getRect(_chipUpdates);
      expect(all.height, 32);
      expect(all.width, updates.width);
      expect(updates.left - all.right, 10);
      expect(all.left, 16 + 12);

      // "Join class" is the 40 high medium button at the right edge.
      final join = tester.getRect(find.widgetWithText(AppButton, 'Join class'));
      expect(join.height, 40);
      expect(join.right, 428 - 16);
    });

    testWidgets('"+ Join class" is a medium filled button with a plus', (
      tester,
    ) async {
      await pumpStudy(tester);
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Join class'),
      );
      expect(button.size, AppButtonSize.medium);
      expect(button.style, AppButtonStyle.filled);
      expect(button.leadingIcon, isNotNull);
      expect(button.onPressed, isNotNull);
    });

    testWidgets('the icon tiles rotate Plume, Sky and Sage', (tester) async {
      await pumpStudy(tester);
      expect(_tileFill(tester, 'ite13'), AppColors.plume100);
      expect(_tileFill(tester, 'csc126'), AppColors.sky100);
      expect(_tileFill(tester, 'it111'), AppColors.sage100);
    });

    testWidgets('a long title ellipsizes on one line', (tester) async {
      await pumpStudy(
        tester,
        overrides: [
          usingClasses(
            _classes([
              _class('ite13', title: 'Introduction to Computing ' * 4),
              _class('csc126', updates: 1),
            ]),
          ),
        ],
      );
      expect(tester.getSize(_rows.at(0)).height, 100);
      final title = tester.widget<Text>(
        find.descendant(of: _row('ite13'), matching: find.byType(Text)).first,
      );
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });
  });

  group('the filter', () {
    testWidgets('"All" is selected at first, in Grey-200', (tester) async {
      await pumpStudy(tester);
      expect(_chipFill(tester, _chipAll), AppColors.grey200);
      expect(_chipFill(tester, _chipUpdates), isNull);
    });

    testWidgets('"New updates" lists only the classes with updates', (
      tester,
    ) async {
      await pumpStudy(tester);
      await tester.tap(find.text('New updates (1)'));
      await tester.pumpAndSettle();
      expect(_listedIds(tester), ['it111']);
      expect(find.text(_it111), findsOneWidget);
      expect(find.text(_ite13), findsNothing);
      expect(find.text(_csc126), findsNothing);
      expect(_chipFill(tester, _chipUpdates), AppColors.grey200);
      expect(_chipFill(tester, _chipAll), isNull);

      // A class keeps its tone when the list is filtered.
      expect(_tileFill(tester, 'it111'), AppColors.sage100);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);
      expect(_chipFill(tester, _chipAll), AppColors.grey200);
    });

    testWidgets('the count is the number of classes with updates', (
      tester,
    ) async {
      await pumpStudy(
        tester,
        overrides: [
          usingClasses(
            _classes([
              _class('a', updates: 1),
              _class('b'),
              _class('c', updates: 5),
              _class('d', updates: 2),
            ]),
          ),
        ],
      );
      expect(find.text('New updates (3)'), findsOneWidget);
      expect(find.text('1 new update'), findsOneWidget);
      expect(find.text('5 new updates'), findsOneWidget);
      expect(find.text('2 new updates'), findsOneWidget);

      await tester.tap(find.text('New updates (3)'));
      await tester.pumpAndSettle();
      expect(_listedIds(tester), ['a', 'c', 'd']);
    });

    testWidgets('with no class updated, the filter shows a note', (
      tester,
    ) async {
      await pumpStudy(
        tester,
        overrides: [
          usingClasses(_classes([_class('a'), _class('b')])),
        ],
      );
      expect(find.text('New updates (0)'), findsOneWidget);
      await tester.tap(find.text('New updates (0)'));
      await tester.pumpAndSettle();
      expect(_rows, findsNothing);
      expect(find.text('No new updates right now.'), findsOneWidget);
      // The chips stay, so the student can go back.
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(_listedIds(tester), ['a', 'b']);
      expect(find.text('No new updates right now.'), findsNothing);
    });

    testWidgets('a joined class shows once the list is invalidated', (
      tester,
    ) async {
      await pumpStudy(tester);
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);

      // What the Join flow does after joining.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MyClassesTab)),
      );
      await container.read(classRepositoryProvider).joinClass('ITE16-2026');
      container.invalidate(classesProvider);
      await tester.pumpAndSettle();

      expect(_listedIds(tester), ['ite13', 'csc126', 'it111', 'ite16']);
      expect(find.text('ITE16 - Database Management Systems'), findsOneWidget);
      expect(find.text('1 new update'), findsOneWidget);
      expect(find.text('New updates (2)'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('+ Join class opens Join a class', (tester) async {
      final router = await pumpStudy(tester);
      await tester.tap(find.text('Join class'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.joinClass);
      expect(find.text('stub: join class'), findsOneWidget);

      // Back returns to the list as it was.
      router.pop();
      await tester.pumpAndSettle();
      expect(location(router), '/');
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);
    });

    testWidgets('a row opens its class page (CF2, D-27)', (tester) async {
      final router = await pumpStudy(tester);
      await tester.tap(find.text('Prof. Rhea Santos'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.classPage('ite13'));
      expect(find.text('stub: class ite13'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(_it111));
      await tester.pumpAndSettle();
      expect(location(router), Routes.classPage('it111'));
    });

    testWidgets('a filtered row opens its own class', (tester) async {
      final router = await pumpStudy(tester);
      await tester.tap(find.text('New updates (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prof. Ara Matias'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.classPage('it111'));
    });
  });

  group('states', () {
    testWidgets('loading shows the loader, then the classes', (tester) async {
      await pumpStudy(tester, config: slowConfig, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_rows, findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.byType(AppLoader), findsNothing);
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);
    });

    testWidgets('empty shows the empty state with a Join class button', (
      tester,
    ) async {
      final router = await pumpStudy(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No classes yet'), findsOneWidget);
      expect(
        find.text('Join a class with the code from your teacher.'),
        findsOneWidget,
      );
      expect(_rows, findsNothing);
      expect(find.byType(ClassesFilterBar), findsNothing);

      await tester.tap(find.widgetWithText(AppButton, 'Join class'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.joinClass);
    });

    testWidgets('error shows the error state, and Try again reloads', (
      tester,
    ) async {
      await pumpStudy(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(_rows, findsNothing);

      // Still failing: it shows the error again.
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Try again shows the classes once the call works', (
      tester,
    ) async {
      final repo = ScriptedClasses();
      var failing = true;
      repo.onFetchClasses = () async {
        if (failing) throw StateError('offline');
        return [_class('a'), _class('b', updates: 1)];
      };
      await pumpStudy(tester, overrides: [usingClasses(repo)]);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(repo.classListCalls, 1);

      failing = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repo.classListCalls, 2);
      expect(find.byType(ErrorState), findsNothing);
      expect(_listedIds(tester), ['a', 'b']);
    });

    testWidgets('leaving while the classes load does not throw', (
      tester,
    ) async {
      final router = await pumpStudy(tester, config: slowConfig, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      router.go(Routes.study); // the tab goes away with the call in flight
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(MyClassesTab), findsNothing);
      await tester.pump(const Duration(seconds: 2)); // the answer lands
      expect(tester.takeException(), isNull);
    });
  });

  group('review centers (INC-50)', () {
    final centerRow = find.byType(ReviewCenterRow);

    Future<void> showCenters(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        centerRow,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists CPA Review Butuan under the classes', (tester) async {
      await pumpStudy(tester);
      await showCenters(tester);
      expect(find.text('Review centers'), findsOneWidget);
      expect(find.text('CPA Review Butuan'), findsOneWidget);
      expect(
        find.text('Organization · Batch 2027 · May board exam'),
        findsOneWidget,
      );
      expect(find.text('214 days to the board exam'), findsOneWidget);
      // Below the last class, in a row as tall as a class row.
      expect(
        tester.getTopLeft(centerRow).dy,
        greaterThan(tester.getBottomLeft(_row('it111')).dy),
      );
      expect(tester.getSize(centerRow).height, 100);
    });

    testWidgets('a row opens the review center (CF7)', (tester) async {
      final router = await pumpStudy(tester);
      await showCenters(tester);
      await tester.tap(centerRow);
      await tester.pumpAndSettle();
      expect(
        find.text('stub: review center cpa-review-butuan'),
        findsOneWidget,
      );
      expect(location(router), Routes.reviewCenter('cpa-review-butuan'));
    });

    testWidgets('"New updates" hides them', (tester) async {
      await pumpStudy(tester);
      await tester.tap(_chipUpdates);
      await tester.pumpAndSettle();
      expect(find.text('Review centers'), findsNothing);
      expect(centerRow, findsNothing);
    });

    testWidgets('hidden when they fail to load; the classes still show', (
      tester,
    ) async {
      await pumpStudy(
        tester,
        overrides: [
          reviewCenterRepositoryProvider.overrideWithValue(
            FakeReviewCenterRepository(errorConfig),
          ),
        ],
      );
      expect(_listedIds(tester), ['ite13', 'csc126', 'it111']);
      expect(find.text('Review centers'), findsNothing);
      expect(centerRow, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hidden when there are none', (tester) async {
      await pumpStudy(
        tester,
        overrides: [
          reviewCenterRepositoryProvider.overrideWithValue(
            FakeReviewCenterRepository(emptyConfig),
          ),
        ],
      );
      expect(_listedIds(tester), isNotEmpty);
      expect(find.text('Review centers'), findsNothing);
    });
  });

  group('layout', () {
    for (final size in const [Size(428, 926), Size(360, 800)]) {
      testWidgets('fits at ${size.width.round()} with every row', (
        tester,
      ) async {
        await pumpStudy(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(find.text('New updates (1)'), findsOneWidget);
        // The title row, the chips and the rows keep their design heights.
        expect(tester.getSize(find.byType(ClassesFilterBar)).height, 48);
        expect(tester.getSize(_rows.first).height, 100);
        // The chip label and the header copy are not cut.
        expect(tester.getSize(_chipUpdates).height, 32);
        expect(_cut(tester, 'New updates (1)'), isFalse);
        expect(_cut(tester, 'My Classes'), isFalse);
        expect(_cut(tester, 'Prof. Rhea Santos'), isFalse);
        expect(_cut(tester, "You're all caught up"), isFalse);
      });
    }

    testWidgets('fits at 360 with larger text', (tester) async {
      await pumpStudy(tester, size: const Size(360, 800), textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(find.text('Join class'), findsOneWidget);
      expect(_listedIds(tester), isNotEmpty);
    });

    testWidgets('scrolls when the classes do not fit', (tester) async {
      await pumpStudy(
        tester,
        size: const Size(360, 640),
        overrides: [
          usingClasses(_classes([for (var i = 0; i < 8; i++) _class('c$i')])),
        ],
      );
      expect(find.text('C0 - Course c0'), findsOneWidget);
      expect(find.text('C7 - Course c7'), findsNothing); // below the fold
      await tester.scrollUntilVisible(
        find.text('C7 - Course c7'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('C7 - Course c7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
