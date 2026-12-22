import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/selectable_card.dart';
import 'package:classmeet/data/fakes/fake_comment_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/presentation/screens/report_comment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// "Report a comment" (GAP-19).

class _Comments extends FakeCommentRepository {
  _Comments() : super(FakeConfig.instant);

  bool fail = false;

  @override
  Future<void> reportComment(
    String commentId, {
    required ReportReason reason,
    String details = '',
  }) async {
    if (fail) throw const RepositoryException('offline');
    return super.reportComment(commentId, reason: reason, details: details);
  }
}

late String _id;

Future<_Comments> _open(
  WidgetTester tester, {
  String? commentId,
  Size size = const Size(428, 926),
}) async {
  final comments = _Comments();
  final any = (await comments.fetchComments(sampleQuestionId)).first;
  _id = commentId ?? any.id;
  useSize(tester, size);
  await pumpHome(
    tester,
    size: size,
    location: Routes.reportComment(_id),
    overrides: [commentRepositoryProvider.overrideWithValue(comments)],
  );
  return comments;
}

AppButton _button(WidgetTester tester, String label) =>
    tester.widget<AppButton>(
      find.ancestor(of: find.text(label), matching: find.byType(AppButton)),
    );

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('quotes the comment; Send waits for a reason', (tester) async {
    final comments = await _open(tester);
    final comment = await comments.fetchComment(_id);
    expect(find.text(ReportCommentScreen.quoteOf(comment)), findsOneWidget);
    expect(_button(tester, ReportCommentScreen.sendLabel).onPressed, isNull);
    await _tap(
      tester,
      find.byKey(ReportCommentScreen.reasonKeyOf(ReportReason.rude)),
    );
    expect(
      tester
          .widget<SelectableCard>(
            find.byKey(ReportCommentScreen.reasonKeyOf(ReportReason.rude)),
          )
          .selected,
      isTrue,
    );
    expect(_button(tester, ReportCommentScreen.sendLabel).onPressed, isNotNull);
  });

  testWidgets('sends the reason and details, then thanks', (tester) async {
    final comments = await _open(tester);
    await _tap(
      tester,
      find.byKey(ReportCommentScreen.reasonKeyOf(ReportReason.misleading)),
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(ReportCommentScreen.detailsKey),
        matching: find.byType(EditableText),
      ),
      ' The acronym is wrong. ',
    );
    await tester.pump();
    await tester.tap(find.text(ReportCommentScreen.sendLabel));
    await tester.pumpAndSettle();
    expect(comments.reports.single, (
      commentId: _id,
      reason: ReportReason.misleading,
      details: 'The acronym is wrong.',
    ));
    expect(find.text(ReportCommentScreen.sentTitle), findsOneWidget);
    await tester.tap(find.text(ReportCommentScreen.doneLabel));
    await tester.pumpAndSettle();
    expect(find.byType(ReportCommentScreen), findsNothing);
  });

  testWidgets('a failed send says so and can try again', (tester) async {
    final comments = await _open(tester);
    comments.fail = true;
    await _tap(
      tester,
      find.byKey(ReportCommentScreen.reasonKeyOf(ReportReason.spam)),
    );
    await tester.tap(find.text(ReportCommentScreen.sendLabel));
    await tester.pumpAndSettle();
    expect(find.text(ReportCommentScreen.failedTitle), findsWidgets);
    comments.fail = false;
    await tester.tap(find.text(ReportCommentScreen.sendLabel));
    await tester.pumpAndSettle();
    expect(find.text(ReportCommentScreen.sentTitle), findsOneWidget);
  });

  testWidgets('an unknown comment shows the error', (tester) async {
    await _open(tester, commentId: 'nope');
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('fits 360 with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
  });
}
