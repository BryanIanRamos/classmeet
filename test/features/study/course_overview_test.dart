import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_card.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/classes_providers.dart';
import 'package:classmeet/features/study/presentation/screens/course_overview_screen.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/course_banner.dart';
import 'package:classmeet/features/study/presentation/widgets/course_reviewer_row.dart';
import 'package:classmeet/features/study/presentation/widgets/course_stat_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart' as app;
import 'classes_test_helpers.dart';

final _ite13 = Routes.course('ite13');

final _rows = find.byType(CourseReviewerRow);

Finder _row(String id) => find.byKey(ValueKey('course-reviewer-$id'));

Finder _tile(CourseStat stat) =>
    find.byKey(ValueKey('course-stat-${stat.name}'));

/// The reviewers listed, top to bottom.
List<String> _listedIds(WidgetTester tester) => [
  for (final row in tester.widgetList<CourseReviewerRow>(_rows))
    row.material.id,
];

/// The card of a reviewer row.
AppCard _cardOf(WidgetTester tester, String id) => tester.widget<AppCard>(
  find.descendant(of: _row(id), matching: find.byType(AppCard)),
);

/// The progress bar of a reviewer row.
AppProgressBar _barOf(WidgetTester tester, String id) =>
    tester.widget<AppProgressBar>(
      find.descendant(of: _row(id), matching: find.byType(AppProgressBar)),
    );

/// The colour of the text [text].
Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

/// Whether any text [text] on screen had to be cut.
bool _cut(WidgetTester tester, String text) => tester
    .renderObjectList<RenderParagraph>(find.text(text))
    .any((paragraph) => paragraph.didExceedMaxLines);

StudyMaterial _reviewer(
  String id, {
  int? week,
  String title = 'Title',
  MaterialSource source = MaterialSource.pdf,
  String? note,
  int? size,
  int done = 0,
  int total = 0,
}) => StudyMaterial(
  id: id,
  classId: 'ite13',
  title: title,
  week: week,
  kind: MaterialKind.reviewer,
  source: source,
  sourceNote: note,
  pagesOrSlides: size,
  readDone: done,
  readTotal: total,
  createdAt: DateTime(2026, 11),
);

ScriptedMaterials _reviewers(List<StudyMaterial> list) =>
    ScriptedMaterials(onFetchMaterials: (_, _) async => list);

ScriptedClasses _course(StudyClass course) =>
    ScriptedClasses(onFetchClass: (_) async => course);

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('default', () {
    testWidgets('shows the bar, the banner, the tiles and the reviewers', (
      tester,
    ) async {
      await pumpStudy(tester, open: _ite13);
      // The back bar and the banner both carry the title.
      expect(find.text('Introduction to Computing'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      expect(find.text('COURSE OVERVIEW'), findsOneWidget);
      expect(find.text('Prof. Rhea Santos'), findsOneWidget);

      expect(find.text('11 reviewers'), findsOneWidget);
      expect(find.text('8 quizzes'), findsOneWidget);
      expect(find.text('5 sets'), findsOneWidget);
      expect(find.text('1 planner'), findsOneWidget);

      expect(find.text('Weekly reviewers'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
      expect(find.text('Week 1: Computer Basics'), findsOneWidget);
      expect(find.text('Week 2: Number Systems'), findsOneWidget);
      expect(find.text('Week 3: Hardware'), findsOneWidget);
      expect(find.text('Week 4: Software'), findsOneWidget);
      expect(richLine('PDF · Merged from 2 files'), findsOneWidget);
      expect(richLine('Photo of handout · OCR'), findsOneWidget);
      expect(richLine('PowerPoint · 24 slides'), findsOneWidget);
      expect(richLine('Word document · 12 pages'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('0%'), findsNWidgets(3));
      expect(_listedIds(tester), ['week-1', 'week-2', 'week-3', 'week-4']);
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('lays out as the design does at 428', (tester) async {
      await pumpStudy(tester, open: _ite13);
      final banner = tester.getRect(find.byType(CourseBanner));
      final tiles = [
        for (final s in CourseStat.values) tester.getRect(_tile(s)),
      ];
      final add = tester.getRect(find.widgetWithText(AppButton, 'Add'));
      final rows = [for (var i = 0; i < 4; i++) tester.getRect(_rows.at(i))];

      // Under the 48 high bar: padding 16, a 100 high banner, gap 16.
      expect(banner.left, 16);
      expect(banner.top, 48 + 16);
      expect(banner.size, const Size(428 - 32, 100));

      // Four tiles 80 high, 8 apart, sharing the width.
      for (final tile in tiles) {
        expect(tile.top, banner.bottom + 16);
        expect(tile.height, 80);
        expect(tile.width, (428 - 32 - 3 * 8) / 4);
      }
      expect(tiles[1].left - tiles[0].right, 8);

      // "Weekly reviewers" row: the 24 high Add button, 28 under the tiles.
      expect(add.height, 24);
      expect(add.right, 428 - 16);
      expect(add.center.dy, tiles.first.bottom + 16 + 14);

      // 108 high rows, 16 apart.
      expect(rows.first.top, tiles.first.bottom + 16 + 28 + 16);
      for (final row in rows) {
        expect(row.size, const Size(428 - 32, 108));
      }
      expect(rows[1].top - rows[0].bottom, 16);
      expect(rows[3].top - rows[2].bottom, 16);
    });

    testWidgets('"+ Add" is a tiny filled button with a plus', (tester) async {
      await pumpStudy(tester, open: _ite13);
      final add = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Add'),
      );
      expect(add.size, AppButtonSize.tiny);
      expect(add.style, AppButtonStyle.filled);
      expect(add.leadingIcon, isNotNull);
      expect(add.onPressed, isNotNull);
    });

    testWidgets('the banner is a plain Sage-50 card', (tester) async {
      await pumpStudy(tester, open: _ite13);
      final card = tester.widget<AppCard>(
        find.descendant(
          of: find.byType(CourseBanner),
          matching: find.byType(AppCard),
        ),
      );
      expect(card.color, AppColors.sage50);
      expect(card.borderColor, isNull);
      expect(card.onTap, isNull);
    });

    testWidgets('only the first reviewer is drawn at full strength', (
      tester,
    ) async {
      await pumpStudy(tester, open: _ite13);

      // Started: Grey-300 outline, Grey-900 title, Sage-500 progress on
      // Grey-200 reading 40%.
      expect(_cardOf(tester, 'week-1').borderColor, AppColors.grey300);
      expect(_colorOf(tester, 'Week 1: Computer Basics'), AppColors.grey900);
      final started = _barOf(tester, 'week-1');
      expect(started.value, 0.4);
      expect(started.segments, 5);
      expect(started.filledSegments, 2);
      expect(started.label, '40%');
      expect(started.color, AppColors.sage500);
      expect(started.trackColor, AppColors.grey200);
      expect(started.labelColor, isNull);

      // Not started: no outline of its own, Grey-400 type, a Grey-100 track.
      for (final id in ['week-2', 'week-3', 'week-4']) {
        expect(_cardOf(tester, id).borderColor, AppColors.grey50, reason: id);
        expect(_cardOf(tester, id).color, AppColors.grey50, reason: id);
        final bar = _barOf(tester, id);
        expect(bar.value, 0, reason: id);
        expect(bar.filledSegments, 0, reason: id);
        expect(bar.label, '0%', reason: id);
        expect(bar.trackColor, AppColors.grey100, reason: id);
        expect(bar.labelColor, AppColors.grey400, reason: id);
      }
      expect(_colorOf(tester, 'Week 2: Number Systems'), AppColors.grey400);
      expect(_colorOf(tester, 'Week 3: Hardware'), AppColors.grey400);
      expect(_colorOf(tester, 'Week 4: Software'), AppColors.grey400);
    });

    testWidgets('a reviewer read to the end is not muted', (tester) async {
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [
          usingMaterials(
            _reviewers([
              _reviewer('done', week: 1, title: 'Done', done: 10, total: 10),
              _reviewer('new', week: 2, title: 'New'),
            ]),
          ),
        ],
      );
      expect(_cardOf(tester, 'done').borderColor, AppColors.grey300);
      expect(_barOf(tester, 'done').filledSegments, 5);
      expect(find.text('100%'), findsOneWidget);
      expect(_cardOf(tester, 'new').borderColor, AppColors.grey50);
    });

    testWidgets('the reviewers come in week order', (tester) async {
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [
          usingMaterials(
            _reviewers([
              _reviewer('w3', week: 3, title: 'Three'),
              _reviewer('loose', title: 'Loose notes'),
              _reviewer('w1', week: 1, title: 'One'),
              _reviewer('w2', week: 2, title: 'Two'),
              _reviewer('w1b', week: 1, title: 'One again'),
            ]),
          ),
        ],
      );
      expect(_listedIds(tester), ['w1', 'w1b', 'w2', 'w3', 'loose']);
      expect(find.text('Week 1: One'), findsOneWidget);
      // Without a week, just the title.
      expect(find.text('Loose notes'), findsOneWidget);
    });

    testWidgets('reads reviewers only', (tester) async {
      final materials = ScriptedMaterials();
      MaterialKind? asked;
      String? askedFor;
      materials.onFetchMaterials = (classId, kind) async {
        asked = kind;
        askedFor = classId;
        return [];
      };
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [usingMaterials(materials)],
      );
      expect(asked, MaterialKind.reviewer);
      expect(askedFor, 'ite13');
    });
  });

  group('the source line', () {
    test('is built from the source, its note and its size', () {
      List<String> parts(StudyMaterial m) => CourseReviewerRow.sourceParts(m);
      expect(parts(_reviewer('a', note: 'Merged from 2 files')), [
        'PDF',
        'Merged from 2 files',
      ]);
      expect(parts(_reviewer('a', source: MaterialSource.photo, note: 'OCR')), [
        'Photo of handout',
        'OCR',
      ]);
      expect(
        parts(_reviewer('a', source: MaterialSource.powerPoint, size: 24)),
        ['PowerPoint', '24 slides'],
      );
      expect(parts(_reviewer('a', source: MaterialSource.word, size: 12)), [
        'Word document',
        '12 pages',
      ]);
      expect(parts(_reviewer('a', size: 1)), ['PDF', '1 page']);
      expect(
        parts(_reviewer('a', source: MaterialSource.powerPoint, size: 1)),
        ['PowerPoint', '1 slide'],
      );
      expect(parts(_reviewer('a', source: MaterialSource.text)), [
        'Pasted text',
      ]);
      expect(parts(_reviewer('a', note: 'Merged from 3 files', size: 20)), [
        'PDF',
        'Merged from 3 files',
        '20 pages',
      ]);
      expect(parts(_reviewer('a', note: '')), ['PDF']);
    });

    test('the title carries the week as a prefix', () {
      expect(
        _reviewer('a', week: 2, title: 'Numbers').weekTitle,
        'Week 2: Numbers',
      );
      expect(_reviewer('a', title: 'Numbers').weekTitle, 'Numbers');
    });

    test(
      'sortedByWeek puts the earliest week first and keeps ties in order',
      () {
        final sorted = sortedByWeek([
          _reviewer('c', week: 2),
          _reviewer('x'),
          _reviewer('a', week: 1),
          _reviewer('b', week: 1),
          _reviewer('y'),
        ]);
        expect([for (final m in sorted) m.id], ['a', 'b', 'c', 'x', 'y']);
      },
    );
  });

  group('the count tiles', () {
    testWidgets('Reviewers is selected, the others are outlined', (
      tester,
    ) async {
      await pumpStudy(tester, open: _ite13);
      AppCard card(CourseStat s) => tester.widget<AppCard>(
        find.descendant(of: _tile(s), matching: find.byType(AppCard)),
      );
      final selected = card(CourseStat.reviewers);
      expect(selected.color, AppColors.sage500);
      expect(selected.onTap, isNull);
      for (final stat in [
        CourseStat.quizzes,
        CourseStat.sets,
        CourseStat.planner,
      ]) {
        expect(card(stat).color, AppColors.grey50, reason: stat.name);
        expect(card(stat).borderColor, AppColors.grey300, reason: stat.name);
        expect(card(stat).onTap, isNotNull, reason: stat.name);
      }
      expect(CourseStatTabs.selected, CourseStat.reviewers);
    });

    testWidgets('the counts follow the course, singular for one', (
      tester,
    ) async {
      const one = StudyClass(
        id: 'ite13',
        code: 'ITE13',
        title: 'Introduction to Computing',
        teacher: 'Prof. Rhea Santos',
        reviewerCount: 1,
        quizCount: 1,
        setCount: 1,
        plannerCount: 1,
      );
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [usingClasses(_course(one))],
      );
      expect(find.text('1 reviewer'), findsOneWidget);
      expect(find.text('1 quiz'), findsOneWidget);
      expect(find.text('1 set'), findsOneWidget);
      expect(find.text('1 planner'), findsOneWidget);
    });

    testWidgets('a course with none says so', (tester) async {
      const none = StudyClass(
        id: 'ite13',
        code: 'ITE13',
        title: 'Introduction to Computing',
        teacher: 'Prof. Rhea Santos',
      );
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [usingClasses(_course(none))],
      );
      expect(find.text('0 reviewers'), findsOneWidget);
      expect(find.text('0 quizzes'), findsOneWidget);
      expect(find.text('0 sets'), findsOneWidget);
      expect(find.text('0 planners'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('+ Add opens Add reviewer', (tester) async {
      final router = await pumpStudy(tester, open: _ite13);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.addReviewer);
      expect(find.text('stub: add reviewer'), findsOneWidget);
    });

    testWidgets('a reviewer opens the reader, started or not', (tester) async {
      final router = await pumpStudy(tester, open: _ite13);
      await tester.tap(find.text('Week 1: Computer Basics'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.reader('week-1'));

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week 3: Hardware'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.reader('week-3'));
      expect(find.text('stub: reader week-3'), findsOneWidget);
    });

    testWidgets('the quizzes, sets and planner tiles open their tools', (
      tester,
    ) async {
      final router = await pumpStudy(tester, open: _ite13);
      for (final (stat, route) in [
        (CourseStat.quizzes, Routes.studyTool('quiz')),
        (CourseStat.sets, Routes.studyTool('flashcards')),
        (CourseStat.planner, Routes.studyPlan),
      ]) {
        await tester.tap(_tile(stat));
        await tester.pumpAndSettle();
        expect(location(router), route, reason: stat.name);
        router.pop();
        await tester.pumpAndSettle();
        expect(location(router), _ite13);
      }
    });

    testWidgets('the Reviewers tile stays on the page', (tester) async {
      final router = await pumpStudy(tester, open: _ite13);
      await tester.tap(_tile(CourseStat.reviewers));
      await tester.pumpAndSettle();
      expect(location(router), _ite13);
      expect(find.text('Weekly reviewers'), findsOneWidget);
    });

    testWidgets('back pops to the page underneath', (tester) async {
      final router = await pumpStudy(tester, open: _ite13);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(router), '/');
      expect(find.text('COURSE OVERVIEW'), findsNothing);
    });

    testWidgets('back goes to My Classes when nothing is underneath', (
      tester,
    ) async {
      final router = await pumpStudy(tester, initialLocation: _ite13);
      expect(find.text('COURSE OVERVIEW'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.studyClasses);
      expect(find.text('stub: study'), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('loading shows the loader under the back bar', (tester) async {
      await pumpStudy(tester, open: _ite13, config: slowConfig, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      expect(find.byType(CourseBanner), findsNothing);

      // The course and its reviewers load together.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(CourseBanner), findsOneWidget);
      expect(_listedIds(tester), ['week-1', 'week-2', 'week-3', 'week-4']);
    });

    testWidgets('the banner shows while the reviewers still load', (
      tester,
    ) async {
      final materials = ScriptedMaterials();
      materials.onFetchMaterials = (_, _) =>
          Future.delayed(const Duration(seconds: 2), () => <StudyMaterial>[]);
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [usingMaterials(materials)],
        settle: false,
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(CourseBanner), findsOneWidget);
      expect(find.text('Weekly reviewers'), findsOneWidget);
      expect(find.byType(AppLoader), findsOneWidget); // the list's
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('No reviewers yet'), findsOneWidget);
    });

    testWidgets('error shows the error state under the back bar', (
      tester,
    ) async {
      final router = await pumpStudy(tester, open: _ite13, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(CourseBanner), findsNothing);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(router), '/');
    });

    testWidgets('an unknown course shows the error state', (tester) async {
      await pumpStudy(tester, open: Routes.course('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.byType(CourseBanner), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
    });

    test('an unknown course fails with a RepositoryException', () async {
      final container = ProviderContainer(
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      final listener = container.listen(courseProvider('nope'), (_, _) {});
      await expectLater(
        container.read(courseProvider('nope').future),
        throwsA(isA<RepositoryException>()),
      );
      listener.close();
    });

    testWidgets('Try again shows the course once the call works', (
      tester,
    ) async {
      final classes = ScriptedClasses();
      var failing = true;
      classes.onFetchClass = (id) async {
        if (failing) throw StateError('offline');
        return const StudyClass(
          id: 'ite13',
          code: 'ITE13',
          title: 'Introduction to Computing',
          teacher: 'Prof. Rhea Santos',
        );
      };
      await pumpStudy(tester, open: _ite13, overrides: [usingClasses(classes)]);
      expect(find.byType(ErrorState), findsOneWidget);
      failing = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(classes.classCalls, 2);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(CourseBanner), findsOneWidget);
    });

    testWidgets('empty shows a line where the reviewers would be', (
      tester,
    ) async {
      final router = await pumpStudy(tester, open: _ite13, config: emptyConfig);
      // The course still loads in every scenario.
      expect(find.byType(CourseBanner), findsOneWidget);
      expect(find.text('Weekly reviewers'), findsOneWidget);
      expect(_rows, findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No reviewers yet'), findsOneWidget);
      expect(find.text('Tap Add to bring in your notes.'), findsOneWidget);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.addReviewer);
    });

    testWidgets('failing reviewers keep the course and retry on their own', (
      tester,
    ) async {
      final classes = ScriptedClasses();
      final materials = ScriptedMaterials();
      var failing = true;
      materials.onFetchMaterials = (classId, kind) async {
        if (failing) throw StateError('offline');
        return [_reviewer('w1', week: 1, title: 'One')];
      };
      await pumpStudy(
        tester,
        open: _ite13,
        overrides: [usingClasses(classes), usingMaterials(materials)],
      );
      // The banner and tiles stay; the list is the error state.
      expect(find.byType(CourseBanner), findsOneWidget);
      expect(find.text('11 reviewers'), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_rows, findsNothing);

      failing = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_listedIds(tester), ['w1']);
      // Only the list was asked for again.
      expect(materials.materialCalls, 2);
      expect(classes.classCalls, 1);
    });

    testWidgets('leaving while the course loads does not throw', (
      tester,
    ) async {
      await pumpStudy(tester, open: _ite13, config: slowConfig, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(); // the pop starts
      await tester.pump(const Duration(seconds: 1)); // route out
      await tester.pump(); // removed; the providers are disposed
      expect(find.byType(CourseOverviewScreen), findsNothing);
      await tester.pump(const Duration(seconds: 2)); // the answers land
      expect(tester.takeException(), isNull);
    });
  });

  group('layout', () {
    for (final size in const [Size(428, 926), Size(360, 800)]) {
      testWidgets('fits at ${size.width.round()}', (tester) async {
        await pumpStudy(tester, open: _ite13, size: size);
        expect(tester.takeException(), isNull);
        // The tile labels, the banner and the headings are not cut.
        for (final text in [
          '11 reviewers',
          '8 quizzes',
          '5 sets',
          '1 planner',
          'COURSE OVERVIEW',
          'Prof. Rhea Santos',
          'Weekly reviewers',
          'Add',
          '40%',
        ]) {
          expect(_cut(tester, text), isFalse, reason: text);
        }
        // The count tiles keep their 80 height and the rows their 108.
        for (final stat in CourseStat.values) {
          expect(tester.getSize(_tile(stat)).height, 80, reason: stat.name);
        }
        expect(tester.getSize(_rows.first).height, 108);
        expect(tester.getSize(find.byType(CourseBanner)).height, 100);
      });
    }

    testWidgets('fits at 360 with larger text', (tester) async {
      await pumpStudy(
        tester,
        open: _ite13,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Weekly reviewers'), findsOneWidget);
    });

    testWidgets('a long course and long reviewer titles stay inside', (
      tester,
    ) async {
      const long = StudyClass(
        id: 'ite13',
        code: 'ITE13',
        title:
            'Introduction to Computing and Information Technology Fundamentals',
        teacher: 'Prof. Rhea Santos-Villanueva of the College of Computing',
        reviewerCount: 120,
        quizCount: 88,
        setCount: 55,
        plannerCount: 11,
      );
      await pumpStudy(
        tester,
        open: _ite13,
        size: const Size(360, 800),
        overrides: [
          usingClasses(_course(long)),
          usingMaterials(
            _reviewers([
              _reviewer(
                'w1',
                week: 1,
                title: 'Computer Basics and the History of Computing Machines',
                note: 'Merged from 12 files and one more very long note',
                done: 1,
                total: 4,
              ),
            ]),
          ),
        ],
      );
      expect(tester.takeException(), isNull);
      // The banner title takes a second line; a reviewer stays one line.
      expect(
        tester.getSize(find.byType(CourseBanner)).height,
        greaterThan(100),
      );
      expect(tester.getSize(_rows.first).height, 108);
    });

    testWidgets('scrolls to the last reviewer at 360x640', (tester) async {
      await pumpStudy(tester, open: _ite13, size: const Size(360, 640));
      await tester.scrollUntilVisible(
        find.text('Week 4: Software'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Week 4: Software'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
  group('in the app', () {
    testWidgets('its route shows the course; a count tile opens its tool', (
      tester,
    ) async {
      await app.pumpHome(tester, location: _ite13);
      expect(find.byType(CourseOverviewScreen), findsOneWidget);
      expect(find.text('COURSE OVERVIEW'), findsOneWidget);
      expect(find.text('11 reviewers'), findsOneWidget);
      expect(_listedIds(tester), ['week-1', 'week-2', 'week-3', 'week-4']);

      await tester.tap(_tile(CourseStat.sets));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.studyTool('flashcards'));
      expect(find.byType(FlashcardsScreen), findsOneWidget);

      // Back from the flashcards lands on the course again.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(app.location(tester), _ite13);
      expect(find.byType(CourseOverviewScreen), findsOneWidget);
    });

    testWidgets('an unknown course id shows the error state', (tester) async {
      await app.pumpHome(tester, location: Routes.course('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.home);
    });
  });
}
