import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/features/create/presentation/widgets/manual_quiz_field_row.dart';
import 'package:classmeet/features/study/application/add_reviewer_controller.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_save_to.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

Color? _borderOf(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(ManualQuizFieldRow),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return ((box.decoration as BoxDecoration).border! as Border).top.color;
}

void main() {
  testWidgets('a field row with an error has an Ember border and a line '
      'under it (INC-116)', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    Widget row(String? error) => ManualQuizFieldRow(
      label: 'Reviewer title',
      hint: 'Name your reviewer',
      controller: controller,
      onChanged: (_) {},
      errorText: error,
    );

    await _pump(tester, row(null));
    expect(_borderOf(tester), AppColors.grey300);

    await _pump(tester, row('Add a title for your reviewer.'));
    expect(_borderOf(tester), AppColors.ember500);
    final line = tester.widget<Text>(
      find.text('Add a title for your reviewer.'),
    );
    expect(line.style!.color, AppColors.ember700);
  });

  testWidgets('Save to with nothing picked says to choose a class', (
    tester,
  ) async {
    Widget saveTo({required bool missing}) => AddReviewerSaveTo(
      status: ClassesStatus.ready,
      classes: const [
        StudyClass(
          id: 'ite13',
          code: 'ITE13',
          title: 'Introduction to Computing',
          teacher: 'Prof. Rhea Santos',
        ),
      ],
      selectedId: null,
      onSelected: (_) {},
      onRetry: () {},
      onJoin: () {},
      missing: missing,
    );
    await _pump(tester, saveTo(missing: false));
    expect(find.text(AddReviewerSaveTo.missingText), findsNothing);
    await _pump(tester, saveTo(missing: true));
    expect(find.text(AddReviewerSaveTo.missingText), findsOneWidget);
  });
}
