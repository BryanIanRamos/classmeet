import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/features/friends/application/sharing_providers.dart';
import 'package:classmeet/features/friends/presentation/widgets/share_sheet.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_owner_credit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

/// The student's reviewer shared by link, and the private one.
const _shared = 'data-structure-reviewer';
const _private = 'data-structures-reviewer';

/// Catches what the app copies; returns a reader of the last text.
String? Function() _catchCopies(WidgetTester tester) {
  String? copied;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return () => copied;
}

/// Opens the reader of [materialId] (the real one).
Future<void> _openReader(
  WidgetTester tester,
  String materialId, {
  Size size = const Size(428, 926),
  double textScale = 1,
}) => pumpFriends(
  tester,
  open: Routes.reader(materialId),
  realReader: true,
  size: size,
  textScale: textScale,
);

Future<void> _openSheet(
  WidgetTester tester,
  String materialId, {
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  await _openReader(tester, materialId, size: size, textScale: textScale);
  await tester.tap(find.byKey(ReaderScreen.shareKey));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Share reviewer (D-35)', () {
    testWidgets("the student's reviewer has a share action", (tester) async {
      await _openReader(tester, _shared);
      expect(find.byKey(ReaderScreen.shareKey), findsOneWidget);
      expect(find.bySemanticsLabel(ReaderScreen.shareLabel), findsOneWidget);
    });

    testWidgets("someone else's reviewer has none", (tester) async {
      await _openReader(tester, 'data-structures-algorithms');
      expect(find.text('Data Structures and Algorithms'), findsWidgets);
      expect(find.byKey(ReaderScreen.shareKey), findsNothing);
    });

    testWidgets("the reader credits someone else's reviewer", (tester) async {
      await _openReader(tester, 'data-structures-algorithms');
      expect(find.byType(ReaderOwnerCredit), findsOneWidget);
      expect(find.text(ReaderOwnerCredit.labelOf('Ara Matias')), findsOne);
      await _tapVisible(tester, find.byType(ReaderOwnerCredit));
      expect(stubOf('person $araMatiasId'), findsOneWidget);
    });

    testWidgets("the student's own reviewer has no credit", (tester) async {
      await _openReader(tester, _shared);
      expect(find.byType(ReaderOwnerCredit), findsNothing);
    });

    testWidgets('a class reviewer credits its teacher', (tester) async {
      await _openReader(tester, 'week-3', size: const Size(360, 640));
      expect(find.text('By Prof. Rhea Santos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the sheet: card, access, no quiz-only toggles', (
      tester,
    ) async {
      await _openSheet(tester, _shared);
      expect(find.text(ShareSheet.titleOf(SharedKind.reviewer)), findsOne);
      expect(find.text('Share reviewer'), findsOneWidget);
      expect(find.text('Data Structure Reviewer'), findsWidgets);
      expect(find.text('CSC126 · 8 pages · by Bryan'), findsOneWidget);
      for (final access in ShareAccess.values) {
        expect(find.byKey(ShareSheet.accessKeyOf(access)), findsOneWidget);
      }
      expect(find.byKey(ShareSheet.rankingKey), findsNothing);
      expect(find.byKey(ShareSheet.challengeKey), findsNothing);
      expect(find.text(ShareSheet.previewLabel), findsOneWidget);
    });

    testWidgets('copy link and the Messenger message', (tester) async {
      final copied = _catchCopies(tester);
      await _openSheet(tester, _shared);
      await _tapVisible(tester, find.byKey(ShareSheet.copyLinkKey));
      expect(copied(), 'classmeet.app/r/R4DS');
      expect(find.text(ShareSheet.linkCopiedNote), findsOneWidget);

      await _tapVisible(tester, find.byKey(ShareSheet.messengerKey));
      expect(
        copied(),
        'Read my reviewer "Data Structure Reviewer" on ClassMeet. '
        'classmeet.app/r/R4DS',
      );
      expect(find.text(ShareSheet.messageCopiedNote), findsOneWidget);

      await _tapVisible(tester, find.byKey(ShareSheet.qrKey));
      expect(
        find.text('Friends open it with code R4DS at classmeet.app/r/R4DS'),
        findsOneWidget,
      );
    });

    testWidgets('a private reviewer shares once it has access', (tester) async {
      final copied = _catchCopies(tester);
      await _openSheet(tester, _private);
      expect(
        find.text(ShareSheet.privateNoteOf(SharedKind.reviewer)),
        findsOneWidget,
      );
      expect(find.text(ShareSheet.previewLabel), findsNothing);
      await _tapVisible(tester, find.byKey(ShareSheet.copyLinkKey));
      await _tapVisible(tester, find.byKey(ShareSheet.messengerKey));
      expect(copied(), isNull);

      await _tapVisible(
        tester,
        find.byKey(ShareSheet.accessKeyOf(ShareAccess.link)),
      );
      await _tapVisible(tester, find.byKey(ShareSheet.copyLinkKey));
      expect(copied(), 'classmeet.app/r/R9DS');
    });

    testWidgets('"See what friends see" opens the link preview', (
      tester,
    ) async {
      await _openSheet(tester, _shared);
      await _tapVisible(tester, find.text(ShareSheet.previewLabel));
      expect(find.text('classmeet.app/r/R4DS'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(428, 926), 1.0),
    ]) {
      testWidgets('no overflow at $size ×$scale', (tester) async {
        await _openSheet(tester, _shared, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('copy helpers', () {
    test('captions and messages by kind', () {
      const reviewer = ShareSettings(
        itemId: 'r',
        kind: SharedKind.reviewer,
        title: 'Notes',
        classCode: '',
        itemCount: 1,
        author: 'Bryan',
        link: 'classmeet.app/r/X1',
      );
      expect(shareCaptionOf(reviewer), '1 page · by Bryan');
      expect(
        shareMessageOf(reviewer),
        'Read my reviewer "Notes" on ClassMeet. classmeet.app/r/X1',
      );
      final quiz = reviewer.copyWith(
        kind: SharedKind.quiz,
        classCode: 'ITE13',
        itemCount: 20,
      );
      expect(shareCaptionOf(quiz), 'ITE13 · 20 items · by Bryan');
      expect(ShareSheet.titleOf(SharedKind.quiz), 'Share quiz');
      expect(
        ShareSheet.privateNoteOf(SharedKind.quiz),
        'Choose who can access the quiz to share its link.',
      );
      expect(shareCodeOf('classmeet.app/r/R4DS'), 'R4DS');
    });
  });
}
