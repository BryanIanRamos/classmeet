import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_badge.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/models/classroom.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/class_page_providers.dart';
import 'package:classmeet/features/study/presentation/widgets/class_material_row.dart';
import 'package:classmeet/features/study/presentation/widgets/class_materials_tab.dart';
import 'package:classmeet/features/study/presentation/widgets/class_member_row.dart';
import 'package:classmeet/features/study/presentation/widgets/class_people_tab.dart';
import 'package:classmeet/features/study/presentation/widgets/class_quiz_card.dart';
import 'package:classmeet/features/study/presentation/widgets/class_quizzes_tab.dart';
import 'package:classmeet/features/study/presentation/widgets/class_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_fonts.dart';
import 'class_page_test_helpers.dart';
import 'classes_test_helpers.dart';

final _materials = Routes.classPage('ite13', tab: 'materials');
final _quizzes = Routes.classPage('ite13', tab: 'quizzes');
final _people = Routes.classPage('ite13', tab: 'people');

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

AppButton _appButton(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label));

Finder _row(String id) => find.byKey(ValueKey('class-material-$id'));
Finder _card(String id) => find.byKey(ValueKey('class-quiz-$id'));
Finder _member(String id) => find.byKey(ValueKey('class-member-$id'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The ITE13 materials with the reviewer readable and the practice set
/// playable.
final _linked = [
  for (final m in ite13Materials)
    switch (m.id) {
      ite13ReviewerId => m.copyWith(studyMaterialId: 'week-1'),
      'ite13-practice-cardinality' => m.copyWith(quizId: 'ite13-quiz-4'),
      'ite13-slides-er' => m.copyWith(studyMaterialId: 'week-2'),
      _ => m,
    },
];

void main() {
  setUpAll(loadAppFonts);

  group('CF3 class materials', () {
    testWidgets('weeks, rows and the download bar as drawn', (tester) async {
      await pumpClassPage(tester, open: _materials);
      for (final text in [
        'Search class materials',
        'Week 6 · Normalization',
        'Lecture slides: Normalization',
        'PDF · 24 pages',
        'New',
        'Reviewer: 1NF to 3NF',
        'Teacher reviewer · 12 min read',
        'Read',
        'AI Explain',
        'Flashcards',
        'Week 5 · ER diagrams',
        'Lecture slides: ER diagrams',
        'PDF · 31 pages · Read',
        'Practice set: Cardinality',
        '10 items · Best score 80%',
        'Download Weeks 5–6 for offline',
        ClassMaterialsTab.syncNote,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Only the new slides carry the badge.
      expect(
        find.descendant(
          of: _row('ite13-slides-normalization'),
          matching: find.byType(AppBadge),
        ),
        findsOneWidget,
      );
      expect(find.byType(AppBadge), findsOneWidget);
    });

    testWidgets('geometry at 428: rows 12 apart, the bar pinned', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _materials);
      final tabs = tester.getRect(find.byType(ClassTabBar<ClassTab>));
      final search = tester.getRect(find.byType(AppTextField));
      expect(search.top, tabs.bottom + 12);
      expect((search.left, search.width), (20, 388));
      final week6 = tester.getRect(find.text('Week 6 · Normalization'));
      expect(week6.top, search.bottom + 12);
      final slides = tester.getRect(_row('ite13-slides-normalization'));
      expect(slides.top, week6.bottom + 12);
      expect((slides.left, slides.width), (20, 388));
      expect(
        tester.getSize(
          find
              .descendant(
                of: _row('ite13-slides-normalization'),
                matching: find.byType(Container),
              )
              .at(1),
        ),
        const Size.square(ClassMaterialRow.thumbSize),
      );
      final reviewer = tester.getRect(_row(ite13ReviewerId));
      expect(reviewer.top, slides.bottom + 12);
      final read = tester.getRect(_button('Read'));
      expect(read.height, AppButtonSize.small.height);
      expect(tester.getRect(_button('AI Explain')).left, read.right + 8);

      final download = tester.getRect(
        _button('Download Weeks 5–6 for offline'),
      );
      expect((download.left, download.width), (20, 388));
      final note = tester.getRect(find.text(ClassMaterialsTab.syncNote));
      expect(note.top, download.bottom + 12);
      expect(note.bottom, 926 - 16);
    });

    testWidgets('the sample reviewer opens in the reader', (tester) async {
      final router = await pumpClassPage(tester, open: _materials);
      await _tap(tester, _button('Read'));
      expect(location(router), Routes.reader(ite13ReviewerId));
    });

    testWidgets('without reader pages nothing opens (GAP-62)', (tester) async {
      final router = await pumpClassPage(
        tester,
        open: _materials,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            ScriptedClassroom(
              materials: [for (final m in ite13Materials) unlinked(m)],
            ),
          ),
        ],
      );
      for (final label in ['Read', 'AI Explain', 'Flashcards']) {
        expect(_appButton(tester, label).onPressed, isNull, reason: label);
      }
      await _tap(tester, _row('ite13-slides-normalization'));
      await _tap(tester, _row('ite13-practice-cardinality'));
      expect(location(router), _materials);
    });

    group('with reader pages', () {
      Future<GoRouter> pump(WidgetTester tester) => pumpClassPage(
        tester,
        open: _materials,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            ScriptedClassroom(materials: _linked),
          ),
        ],
      );

      testWidgets('Read opens the reader', (tester) async {
        final router = await pump(tester);
        await _tap(tester, _button('Read'));
        expect(location(router), Routes.reader('week-1'));
      });

      testWidgets('AI Explain opens its explanation (CS11)', (tester) async {
        final router = await pump(tester);
        await _tap(tester, _button('AI Explain'));
        expect(location(router), Routes.readerExample('week-1'));
      });

      testWidgets('Flashcards opens the flashcards (CS6)', (tester) async {
        final router = await pump(tester);
        await _tap(tester, _button('Flashcards'));
        expect(location(router), Routes.studyTool('flashcards'));
      });

      testWidgets('slides open in the reader', (tester) async {
        final router = await pump(tester);
        await _tap(tester, _row('ite13-slides-er'));
        expect(location(router), Routes.reader('week-2'));
      });

      testWidgets('a practice set plays its quiz (AQ1)', (tester) async {
        final router = await pump(tester);
        await _tap(tester, _row('ite13-practice-cardinality'));
        expect(location(router), Routes.assignedQuiz('ite13-quiz-4'));
      });
    });

    testWidgets('the download button opens Downloads (90)', (tester) async {
      final router = await pumpClassPage(tester, open: _materials);
      await _tap(tester, _button('Download Weeks 5–6 for offline'));
      expect(location(router), Routes.downloads);
    });

    testWidgets('Course overview opens frame 85 for the class', (tester) async {
      final router = await pumpClassPage(tester, open: _materials);
      expect(find.byKey(ClassMaterialsTab.overviewKey), findsOneWidget);
      await _tap(tester, find.byKey(ClassMaterialsTab.overviewKey));
      expect(location(router), Routes.course('ite13'));
    });

    testWidgets('Course overview stays while the list is empty', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _materials, config: emptyConfig);
      expect(find.byKey(ClassMaterialsTab.overviewKey), findsOneWidget);
    });

    testWidgets('the search keeps matching titles and topics', (tester) async {
      await pumpClassPage(tester, open: _materials);
      await tester.enterText(find.byType(EditableText), 'diagram');
      await tester.pumpAndSettle();
      expect(find.text('Week 6 · Normalization'), findsNothing);
      expect(find.text('Week 5 · ER diagrams'), findsOneWidget);
      expect(_row('ite13-slides-er'), findsOneWidget);
      expect(_row('ite13-practice-cardinality'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'reviewer');
      await tester.pumpAndSettle();
      expect(_row(ite13ReviewerId), findsOneWidget);
      expect(_row('ite13-slides-normalization'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(ClassMaterialsTab.noMatchTitle), findsOneWidget);
      // The download bar stays: it is about the class, not the search.
      expect(_button('Download Weeks 5–6 for offline'), findsOneWidget);
    });

    testWidgets('empty: a note, no search and no download (GAP-62)', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _materials, config: emptyConfig);
      expect(find.text(ClassMaterialsTab.emptyTitle), findsOneWidget);
      expect(find.byType(AppTextField), findsNothing);
      expect(find.textContaining('Download'), findsNothing);
    });

    testWidgets('a failing load retries', (tester) async {
      var fail = true;
      final classroom = _FlakyMaterials(() => fail);
      await pumpClassPage(
        tester,
        open: _materials,
        overrides: [classroomRepositoryProvider.overrideWithValue(classroom)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(ClassTabBar<ClassTab>), findsOneWidget);
      fail = false;
      await _tap(tester, find.text('Try again'));
      expect(find.byType(ErrorState), findsNothing);
      expect(_row(ite13ReviewerId), findsOneWidget);
    });
  });

  group('CF4 class quizzes', () {
    testWidgets('chips and cards as drawn', (tester) async {
      await pumpClassPage(tester, open: _quizzes);
      for (final text in [
        'All',
        'To do',
        'Done',
        'Missed',
        'Recap quiz: Normalization',
        'Practice · 5 items · Due tonight, 11:59 PM',
        'Start',
        'Quiz 4: Normalization',
        'Graded · 20 items · 30 min · Due Fri, Dec 11',
        'View details',
        'Quiz 3: ER diagrams',
        'Graded · 18/20 · Answers and comments unlocked',
        'Review answers',
      ]) {
        expect(find.text(text).first, findsOneWidget, reason: text);
      }
      await tester.dragUntilVisible(
        _card('ite13-long-quiz-2'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Practice · Unlimited attempts · Best 80%'),
        findsOneWidget,
      );
      expect(find.text('Graded · Closed Dec 2'), findsOneWidget);
    });

    testWidgets('geometry at 428: chips 8 apart, cards 12 apart', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _quizzes);
      final all = tester.getRect(find.byKey(ClassQuizzesTab.chipKeyOf(null)));
      final toDo = tester.getRect(
        find.byKey(ClassQuizzesTab.chipKeyOf(ClassQuizStatus.toDo)),
      );
      expect(toDo.left, all.right + 8);
      expect(all.height, 36);
      final tabs = tester.getRect(find.byType(ClassTabBar<ClassTab>));
      expect(all.top, tabs.bottom + 12);
      final recap = tester.getRect(_card(ite13RecapQuizId));
      expect(recap.top, all.bottom + 12);
      expect((recap.left, recap.width), (20, 388));
      final quiz4 = tester.getRect(_card(ite13Quiz4Id));
      expect(quiz4.top, recap.bottom + 12);
      expect(
        tester.getSize(_button('Start')).height,
        AppButtonSize.small.height,
      );
    });

    testWidgets('a chip keeps its quizzes', (tester) async {
      await pumpClassPage(tester, open: _quizzes);
      await _tap(
        tester,
        find.byKey(ClassQuizzesTab.chipKeyOf(ClassQuizStatus.done)),
      );
      expect(_card(ite13Quiz3Id), findsOneWidget);
      expect(_card('ite13-practice-sql'), findsOneWidget);
      expect(_card(ite13RecapQuizId), findsNothing);
      expect(_card('ite13-long-quiz-2'), findsNothing);

      await _tap(
        tester,
        find.byKey(ClassQuizzesTab.chipKeyOf(ClassQuizStatus.missed)),
      );
      expect(_card('ite13-long-quiz-2'), findsOneWidget);
      expect(_card(ite13Quiz3Id), findsNothing);

      await _tap(tester, find.byKey(ClassQuizzesTab.chipKeyOf(null)));
      expect(_card(ite13RecapQuizId), findsOneWidget);
    });

    testWidgets('a chip without quizzes says so (GAP-62)', (tester) async {
      await pumpClassPage(
        tester,
        open: _quizzes,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            ScriptedClassroom(
              quizzes: [
                for (final q in ite13Quizzes(classNow))
                  if (q.status != ClassQuizStatus.missed) q,
              ],
            ),
          ),
        ],
      );
      await _tap(
        tester,
        find.byKey(ClassQuizzesTab.chipKeyOf(ClassQuizStatus.missed)),
      );
      expect(find.text('No missed quizzes'), findsOneWidget);
    });

    testWidgets('Start and View details open the quiz page (CF5)', (
      tester,
    ) async {
      final router = await pumpClassPage(tester, open: _quizzes);
      await _tap(tester, _button('Start'));
      expect(location(router), Routes.classQuiz('ite13', ite13RecapQuizId));
      router.pop();
      await tester.pumpAndSettle();
      await _tap(tester, _button('View details'));
      expect(location(router), Routes.classQuiz('ite13', ite13Quiz4Id));
    });

    testWidgets('Review answers opens the Mistake Bank (127)', (tester) async {
      final router = await pumpClassPage(tester, open: _quizzes);
      await _tap(tester, _button('Review answers'));
      expect(location(router), Routes.mistakeBank);
    });

    testWidgets('empty: no chips, a note (GAP-62)', (tester) async {
      await pumpClassPage(tester, open: _quizzes, config: emptyConfig);
      expect(find.text(ClassQuizzesTab.emptyTitle), findsOneWidget);
      expect(find.text(ClassQuizzesTab.allLabel), findsNothing);
    });

    testWidgets('error: the tab retries alone', (tester) async {
      await pumpClassPage(
        tester,
        open: _quizzes,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            _FlakyMaterials(() => true, quizzesToo: true),
          ),
        ],
      );
      expect(find.byType(ClassTabBar<ClassTab>), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
    });
  });

  group('CF6 class people', () {
    testWidgets('the teacher, classmates and the note as drawn', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _people);
      for (final text in [
        'Teacher',
        'Prof. Rhea Santos',
        'Teacher · CSU',
        'Classmates (38)',
        'Search',
        'Ara Dela Cruz',
        'Kim Navarro',
        'Paolo Reyes',
        'Jasmine Uy',
        'Miguel Tan',
        'Friends',
        'Requested',
        ClassPeopleTab.privacyNote,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('BSIT 2A'), findsNWidgets(5));
      expect(_button('Add friend'), findsNWidgets(3));
      expect(find.textContaining('5.5b'), findsNothing);
    });

    testWidgets('geometry at 428: rows 36, 12 apart', (tester) async {
      await pumpClassPage(tester, open: _people);
      final tabs = tester.getRect(find.byType(ClassTabBar<ClassTab>));
      final teacher = tester.getRect(find.text('Teacher'));
      expect(teacher.top, tabs.bottom + 12);
      expect(teacher.left, 20);
      final ara = tester.getRect(_member('ara-dela-cruz'));
      final kim = tester.getRect(_member('kim-navarro'));
      expect(kim.top, ara.bottom + 12);
      expect((ara.left, ara.width), (20, 388));
      expect(
        tester.getSize(
          find
              .descendant(
                of: _member('kim-navarro'),
                matching: find.byType(Container),
              )
              .first,
        ),
        const Size.square(ClassMemberRow.avatarSize),
      );
      final add = tester.getRect(
        find.descendant(
          of: _member('kim-navarro'),
          matching: _button('Add friend'),
        ),
      );
      expect(add.right, 408);
    });

    testWidgets('Add friend sends a request and shows Requested', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _people);
      final kim = find.descendant(
        of: _member('kim-navarro'),
        matching: _button('Add friend'),
      );
      await _tap(tester, kim);
      expect(kim, findsNothing);
      expect(
        find.descendant(
          of: _member('kim-navarro'),
          matching: find.text('Requested'),
        ),
        findsOneWidget,
      );
      expect(_button('Add friend'), findsNWidgets(2));

      // The request sticks: back on the tab after another, still Requested.
      await _tap(tester, find.byKey(ClassTabBar.keyOf(ClassTab.stream)));
      await _tap(tester, find.byKey(ClassTabBar.keyOf(ClassTab.people)));
      expect(find.text('Requested'), findsNWidgets(2));
    });

    testWidgets('a failed request says so and keeps Add friend (GAP-63)', (
      tester,
    ) async {
      await pumpClassPage(
        tester,
        open: _people,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(_FailingFriends()),
        ],
      );
      final kim = find.descendant(
        of: _member('kim-navarro'),
        matching: _button('Add friend'),
      );
      await _tap(tester, kim);
      expect(find.text(ClassPeopleTab.failedTitle), findsOneWidget);
      expect(kim, findsOneWidget);
      expect(tester.widget<AppButton>(kim).onPressed, isNotNull);
    });

    testWidgets('Search keeps matching classmates; Cancel clears it', (
      tester,
    ) async {
      await pumpClassPage(tester, open: _people);
      await _tap(tester, find.text('Search'));
      expect(find.byType(AppTextField), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'pa');
      await tester.pumpAndSettle();
      expect(_member('paolo-reyes'), findsOneWidget);
      expect(_member('kim-navarro'), findsNothing);
      // The teacher always shows.
      expect(find.text('Prof. Rhea Santos'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(ClassPeopleTab.noMatchTitle), findsOneWidget);

      await _tap(tester, find.text('Cancel'));
      expect(find.byType(AppTextField), findsNothing);
      expect(_member('kim-navarro'), findsOneWidget);
    });

    testWidgets('empty: the teacher, no classmates (GAP-63)', (tester) async {
      await pumpClassPage(tester, open: _people, config: emptyConfig);
      expect(find.text('Prof. Rhea Santos'), findsOneWidget);
      expect(find.text('Classmates (0)'), findsOneWidget);
      expect(find.text(ClassPeopleTab.emptyTitle), findsOneWidget);
      expect(find.text('Search'), findsNothing);
    });

    testWidgets('a class without designed people: its teacher (GAP-58)', (
      tester,
    ) async {
      await pumpClassPage(
        tester,
        open: Routes.classPage('csc126', tab: 'people'),
      );
      expect(find.text('Prof. Joshua Bete'), findsOneWidget);
      expect(find.text(ClassPeopleTab.emptyTitle), findsOneWidget);
    });

    testWidgets('error: the tab retries alone', (tester) async {
      var fail = true;
      await pumpClassPage(
        tester,
        open: _people,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            _FailingFriends(roster: () => fail),
          ),
        ],
      );
      expect(find.byType(ClassTabBar<ClassTab>), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      fail = false;
      await _tap(tester, find.text('Try again'));
      expect(find.text('Classmates (38)'), findsOneWidget);
    });
  });

  group('fits', () {
    for (final open in [_materials, _quizzes, _people]) {
      for (final (size, scale) in [
        (const Size(360, 640), 1.0),
        (const Size(320, 640), 1.3),
      ]) {
        testWidgets('$open at ${size.width.toInt()} × $scale', (tester) async {
          await pumpClassPage(tester, open: open, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('logic', () {
    test('weeks keep their order; the search drops empty weeks', () {
      final weeks = classWeeksOf(ite13Materials);
      expect(
        [for (final w in weeks) (w.week, w.topic, w.materials.length)],
        [(6, 'Normalization', 2), (5, 'ER diagrams', 2)],
      );
      expect(
        classWeeksOf(ite13Materials, query: '  normal ').map((w) => w.week),
        [6],
      );
      expect(classWeeksOf(ite13Materials, query: 'nothing'), isEmpty);
    });

    test('the download label spans the weeks', () {
      expect(downloadLabelOf(ite13Materials), 'Download Weeks 5–6 for offline');
      expect(
        downloadLabelOf(ite13Materials.take(2).toList()),
        'Download Week 6 for offline',
      );
      expect(downloadLabelOf(const []), isNull);
    });

    test('quiz facts per status and mode', () {
      final quizzes = ite13Quizzes(classNow);
      String facts(int i) => ClassQuizCard.factsOf(quizzes[i], classNow);
      expect(facts(0), 'Practice · 5 items · Due tonight, 11:59 PM');
      expect(facts(1), 'Graded · 20 items · 30 min · Due Fri, Dec 11');
      expect(facts(2), 'Graded · 18/20 · Answers and comments unlocked');
      expect(facts(3), 'Practice · Unlimited attempts · Best 80%');
      expect(facts(4), 'Graded · Closed Dec 2');
      expect(
        ClassQuizCard.factsOf(
          quizzes[2].copyWith(answersUnlocked: false),
          classNow,
        ),
        'Graded · 18/20 · Answers unlock after the due date',
      );
      expect(
        ClassQuizCard.factsOf(quizzes[3].copyWith(attempts: 2), classNow),
        'Practice · 2 attempts · Best 80%',
      );
    });

    test('chips filter by status', () {
      final quizzes = ite13Quizzes(classNow);
      expect(classQuizzesOf(quizzes, null), hasLength(5));
      expect(classQuizzesOf(quizzes, ClassQuizStatus.toDo), hasLength(2));
      expect(classQuizzesOf(quizzes, ClassQuizStatus.missed), hasLength(1));
    });
  });
}

/// A classroom whose materials (and, with [quizzesToo], quizzes) fail while
/// [failing] says so.
class _FlakyMaterials extends ScriptedClassroom {
  _FlakyMaterials(this.failing, {this.quizzesToo = false});

  final bool Function() failing;
  final bool quizzesToo;

  @override
  Future<List<ClassMaterial>> fetchMaterials(String classId) => failing()
      ? Future.error(const RepositoryException('materials down'))
      : super.fetchMaterials(classId);

  @override
  Future<List<ClassQuiz>> fetchQuizzes(String classId) =>
      quizzesToo && failing()
      ? Future.error(const RepositoryException('quizzes down'))
      : super.fetchQuizzes(classId);
}

/// A classroom whose friend requests fail, and whose roster fails while
/// [roster] says so.
class _FailingFriends extends ScriptedClassroom {
  _FailingFriends({this.roster});

  final bool Function()? roster;

  @override
  Future<ClassRoster> fetchRoster(String classId) => roster?.call() ?? false
      ? Future.error(const RepositoryException('roster down'))
      : super.fetchRoster(classId);

  @override
  Future<ClassMember> requestFriend(String classId, String memberId) =>
      Future.error(const RepositoryException('request down'));
}
