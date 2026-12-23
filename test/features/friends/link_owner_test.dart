import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/people.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_button.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_failed_alert.dart';
import 'package:classmeet/features/friends/presentation/widgets/owner_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

/// Joshua Bete's reviewer: the student doesn't follow him yet.
const _joshua = 'R3VC';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _followOf(String personId) => find.byKey(FollowButton.keyOf(personId));

String _labelOf(WidgetTester tester, String personId) {
  final button = find.descendant(
    of: _followOf(personId),
    matching: find.byType(Text),
  );
  return tester.widget<Text>(button.first).data!;
}

void main() {
  group('a reviewer link credits its owner (D-35)', () {
    testWidgets('title, line, owner card and Read now', (tester) async {
      await pumpFriends(tester, open: Routes.sharedLink('R7DA'));
      expect(find.text('classmeet.app/r/R7DA'), findsOneWidget);
      expect(
        find.text(
          'Ara Matias shared a reviewer: Data Structures and Algorithms',
        ),
        findsOneWidget,
      );
      expect(find.text('18 pages'), findsOneWidget);
      expect(find.byType(OwnerCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(OwnerCard),
          matching: find.text('Ara Matias'),
        ),
        findsOneWidget,
      );
      expect(find.text('@ara.m · BSCS 3A · CSU'), findsOneWidget);
      // The student follows Ara Matias already.
      expect(_labelOf(tester, araMatiasId), FollowButton.followingLabel);
      expect(find.text(SharedLinkScreen.playLabel), findsNothing);
      expect(find.text(SharedLinkScreen.getAppReviewerLabel), findsOneWidget);

      await _tapVisible(tester, find.text(SharedLinkScreen.readLabel));
      expect(stubOf('reader data-structures-algorithms'), findsOneWidget);
    });

    testWidgets('the class code joins the line', (tester) async {
      await pumpFriends(tester, open: Routes.sharedLink(_joshua));
      expect(find.text('32 pages · CSC126'), findsOneWidget);
    });

    testWidgets('Follow, then Following, then Follow again', (tester) async {
      final people = ScriptedPeople();
      await pumpFriends(
        tester,
        open: Routes.sharedLink(_joshua),
        people: people,
      );
      expect(_labelOf(tester, joshuaBeteId), FollowButton.followLabel);
      await _tapVisible(tester, _followOf(joshuaBeteId));
      expect(_labelOf(tester, joshuaBeteId), FollowButton.followingLabel);
      expect(await people.fetchFollowingIds(), contains(joshuaBeteId));
      expect((await people.fetchPerson(joshuaBeteId)).followers, 4);

      await _tapVisible(tester, _followOf(joshuaBeteId));
      expect(_labelOf(tester, joshuaBeteId), FollowButton.followLabel);
      expect(await people.fetchFollowingIds(), isNot(contains(joshuaBeteId)));
    });

    testWidgets('a failed follow flips back under an alert', (tester) async {
      await pumpFriends(
        tester,
        open: Routes.sharedLink(_joshua),
        people: ScriptedPeople(failFollows: true),
      );
      await _tapVisible(tester, _followOf(joshuaBeteId));
      expect(_labelOf(tester, joshuaBeteId), FollowButton.followLabel);
      expect(find.text("Couldn't follow Joshua Bete"), findsOneWidget);
      expect(find.text(FollowFailedAlert.message), findsOneWidget);

      expect(find.byType(AppAlert), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AppAlert),
          matching: find.byIcon(AppIcons.x),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FollowFailedAlert), findsNothing);
    });

    testWidgets('the owner opens their profile', (tester) async {
      await pumpFriends(tester, open: Routes.sharedLink(_joshua));
      expect(
        find.bySemanticsLabel(
          OwnerCard.semanticLabelOf(
            const PersonBrief(
              id: joshuaBeteId,
              name: 'Joshua Bete',
              handle: '@joshua.b',
              caption: 'BSIT 3B · CSU',
            ),
          ),
        ),
        findsOneWidget,
      );
      await _tapVisible(tester, find.byKey(OwnerCard.personKey));
      expect(stubOf('person $joshuaBeteId'), findsOneWidget);
    });

    testWidgets("the student's own link says You and opens PP1", (
      tester,
    ) async {
      await pumpFriends(
        tester,
        open: Routes.sharedLink(sampleReviewerShareCode),
      );
      expect(
        find.text('Bryan shared a reviewer: Data Structure Reviewer'),
        findsOneWidget,
      );
      expect(find.text('8 pages · CSC126'), findsOneWidget);
      expect(find.text(OwnerCard.youLabel), findsOneWidget);
      expect(find.byType(FollowButton), findsNothing);
      await _tapVisible(tester, find.byKey(OwnerCard.personKey));
      expect(stubOf('profile'), findsOneWidget);
    });

    testWidgets('a quiz link credits its owner too', (tester) async {
      await pumpFriends(tester, open: Routes.sharedLink(sampleShareCode));
      expect(find.byType(OwnerCard), findsOneWidget);
      expect(find.text(SharedLinkScreen.playLabel), findsOneWidget);
      expect(find.text(SharedLinkScreen.getAppLabel), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(428, 926), 1.0),
    ]) {
      testWidgets('no overflow at $size ×$scale', (tester) async {
        await pumpFriends(
          tester,
          open: Routes.sharedLink(_joshua),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('copy by kind', () {
    const reviewer = SharedLinkPreview(
      code: 'X',
      link: 'classmeet.app/r/X',
      owner: PersonBrief(id: 'a', name: 'Ara', handle: '@ara'),
      kind: SharedKind.reviewer,
      itemId: 'r',
      title: 'Notes',
      itemCount: 1,
    );
    expect(SharedLinkScreen.titleOf(reviewer), 'Ara shared a reviewer: Notes');
    expect(SharedLinkScreen.lineOf(reviewer), '1 page');
    expect(SharedLinkScreen.openRouteOf(reviewer), Routes.reader('r'));
    final quiz = reviewer.copyWith(kind: SharedKind.quiz, scoreToBeat: 1);
    expect(SharedLinkScreen.titleOf(quiz), 'Ara challenged you: Notes');
    expect(SharedLinkScreen.lineOf(quiz), '1 question · score to beat: 1/1');
    expect(SharedLinkScreen.openRouteOf(quiz), Routes.quizSetup('r'));
  });
}
