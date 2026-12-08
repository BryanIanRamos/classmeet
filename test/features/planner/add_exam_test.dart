import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/features/planner/application/add_exam_controller.dart';
import 'package:classmeet/features/planner/presentation/screens/add_exam_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test_helpers.dart';

bool _selected(WidgetTester tester, Key key) =>
    tester.widget<AppChip>(find.byKey(key)).selected;

AppButton _save(WidgetTester tester) => tester.widget<AppButton>(
  find.widgetWithText(AppButton, AddExamScreen.saveLabel),
);

Future<void> _tapChip(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AP7 starts as drawn: a midterm a week ahead, all topics', (
    tester,
  ) async {
    await pumpPlanner(tester, open: Routes.addExam);
    expect(find.text(AddExamScreen.title), findsOneWidget);
    expect(find.text(AddExamScreen.heading), findsOneWidget);
    for (final type in ExamType.values) {
      expect(find.text(type.label), findsOneWidget);
    }
    expect(_selected(tester, AddExamScreen.typeKeyOf(ExamType.midterm)), true);
    expect(_selected(tester, AddExamScreen.typeKeyOf(ExamType.quiz)), false);
    expect(find.text('Data Structures'), findsOneWidget);
    expect(find.text('ITE 13'), findsOneWidget);
    expect(find.text('GE Math'), findsOneWidget);
    expect(
      _selected(tester, AddExamScreen.subjectKeyOf(dataStructuresSubject)),
      true,
    );
    expect(find.text('Thu, Dec 3, 2026'), findsOneWidget);
    expect(find.text('8:00 AM'), findsOneWidget);
    for (final topic in planSubjects.first.topics) {
      expect(_selected(tester, AddExamScreen.topicKeyOf(topic)), true);
    }
    expect(
      find.text(
        'From your Data Structures reviewers. Readiness is measured on these '
        'topics.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text(AddExamScreen.nudgeTitle),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(AddExamScreen.remindTitle), findsOneWidget);
    expect(
      _selected(tester, AddExamScreen.reminderKeyOf(ExamReminder.weekBefore)),
      false,
    );
    for (final r in [
      ExamReminder.threeDaysBefore,
      ExamReminder.dayBefore,
      ExamReminder.morningOf,
    ]) {
      expect(_selected(tester, AddExamScreen.reminderKeyOf(r)), true);
    }
    expect(find.text('A short session every day at 7:00 PM'), findsOneWidget);
    expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isTrue);
    expect(_save(tester).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new subject picks all its topics; no topic, no save', (
    tester,
  ) async {
    await pumpPlanner(tester, open: Routes.addExam);
    await _tapChip(tester, AddExamScreen.subjectKeyOf(ite13Subject));
    expect(_selected(tester, AddExamScreen.subjectKeyOf(ite13Subject)), true);
    expect(find.text('Networks'), findsOneWidget);
    expect(find.text('Arrays'), findsNothing);
    expect(_selected(tester, AddExamScreen.topicKeyOf('Networks')), true);
    expect(find.textContaining('From your ITE 13 reviewers'), findsOneWidget);

    for (final topic in planSubjects[1].topics) {
      await _tapChip(tester, AddExamScreen.topicKeyOf(topic));
    }
    expect(find.text(AddExamScreen.noTopicNote), findsOneWidget);
    expect(_save(tester).onPressed, isNull);
    await _tapChip(tester, AddExamScreen.topicKeyOf('Hardware'));
    expect(find.text(AddExamScreen.noTopicNote), findsNothing);
    expect(_save(tester).onPressed, isNotNull);
  });

  testWidgets('the date picker sets the day', (tester) async {
    await pumpPlanner(tester, open: Routes.addExam);
    await tester.tap(find.byKey(AddExamScreen.dateFieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Thu, Dec 10, 2026'), findsOneWidget);
  });

  testWidgets('saving sends the form and opens the plan in its place', (
    tester,
  ) async {
    final repo = ScriptedPlan();
    final router = await pumpPlanner(tester, repo: repo);
    await tester.tap(find.text('Add exam'));
    await tester.pumpAndSettle();
    await _tapChip(tester, AddExamScreen.typeKeyOf(ExamType.finals));
    await _tapChip(tester, AddExamScreen.subjectKeyOf(geMathSubject));
    await _tapChip(tester, AddExamScreen.topicKeyOf('Logic'));
    await _tapChip(
      tester,
      AddExamScreen.reminderKeyOf(ExamReminder.weekBefore),
    );
    await tester.ensureVisible(find.byType(AppToggle));
    await tester.tap(find.byType(AppToggle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AddExamScreen.saveLabel));
    await tester.pumpAndSettle();
    final draft = repo.lastDraft!;
    expect(draft.type, ExamType.finals);
    expect(draft.subjectId, geMathSubject);
    expect(draft.topics, ['Sets', 'Functions', 'Statistics']);
    expect(draft.startsAt, DateTime(2026, 12, 3, 8));
    expect(draft.reminders, ExamReminder.values);
    expect(draft.dailyNudge, isFalse);
    expect(stubOf('plan exam-added-1'), findsOneWidget);

    // Back skips the form: the planner, with the new exam under Upcoming.
    router.pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('GE Math Finals'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Thursday, December 3'), findsOneWidget);
  });

  testWidgets('a failed save shows an alert and keeps the form', (
    tester,
  ) async {
    await pumpPlanner(
      tester,
      open: Routes.addExam,
      repo: ScriptedPlan(failSaves: true),
    );
    await tester.tap(find.text(AddExamScreen.saveLabel));
    await tester.pumpAndSettle();
    expect(find.text(AddExamScreen.failedTitle), findsOneWidget);
    expect(find.text(AddExamScreen.failedMessage), findsOneWidget);
    expect(find.text(AddExamScreen.heading), findsOneWidget);
    final alert = tester.widget<AppAlert>(find.byType(AppAlert));
    alert.onClose!();
    await tester.pumpAndSettle();
    expect(find.byType(AppAlert), findsNothing);
  });

  testWidgets('no subjects: a note and no save', (tester) async {
    await pumpPlanner(
      tester,
      open: Routes.addExam,
      repo: ScriptedPlan(subjects: const []),
    );
    expect(find.text(AddExamScreen.noSubjectsTitle), findsOneWidget);
    expect(_save(tester).onPressed, isNull);
  });

  testWidgets('a failed load retries', (tester) async {
    final repo = _FlakySubjects();
    await pumpPlanner(tester, open: Routes.addExam, repo: repo);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(_save(tester).onPressed, isNull);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(AddExamScreen.heading), findsOneWidget);
  });

  testWidgets('fits at 360 and with large text', (tester) async {
    await pumpPlanner(tester, open: Routes.addExam, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await pumpPlanner(
      tester,
      open: Routes.addExam,
      size: const Size(360, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });

  group('form state', () {
    final now = DateTime(2026, 11, 26, 9, 41);
    final form = AddExamState(
      subjects: planSubjects,
      subjectId: dataStructuresSubject,
      date: DateTime(2026, 11, 26),
      topics: const {'Trees'},
    );

    test('a time already gone cannot be saved', () {
      expect(form.startsAt, DateTime(2026, 11, 26, 8));
      expect(form.isAhead(now), isFalse);
      expect(form.canSave(now), isFalse);
      final later = form.copyWith(time: (hour: 10, minute: 30));
      expect(later.canSave(now), isTrue);
      expect(later.copyWith(saving: true).canSave(now), isFalse);
      expect(later.copyWith(topics: const {}).canSave(now), isFalse);
    });

    test('the draft keeps syllabus and reminder order', () {
      final draft = form
          .copyWith(
            topics: const {'Hashing', 'Arrays'},
            reminders: const {ExamReminder.morningOf, ExamReminder.weekBefore},
          )
          .draft;
      expect(draft.topics, ['Arrays', 'Hashing']);
      expect(draft.reminders, [
        ExamReminder.weekBefore,
        ExamReminder.morningOf,
      ]);
    });
  });
}

class _FlakySubjects extends ScriptedPlan {
  var _failed = false;

  @override
  Future<List<PlanSubject>> fetchSubjects() {
    if (!_failed) {
      _failed = true;
      return Future.error(StateError('subjects down'));
    }
    return super.fetchSubjects();
  }
}
