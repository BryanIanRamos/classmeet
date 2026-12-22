import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_badge.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/people.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_button.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_counts_line.dart';
import 'package:classmeet/features/profile/presentation/widgets/mascot_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);

Future<void> _openPerson(
  WidgetTester tester,
  String personId, {
  ScriptedPeople? people,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
}) => pumpFriends(
  tester,
  open: Routes.person(personId),
  realPerson: true,
  people: people,
  config: config,
  size: size,
  textScale: textScale,
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

String _followLabel(WidgetTester tester, String personId) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byKey(FollowButton.keyOf(personId)),
            matching: find.byType(Text),
          )
          .first,
    )
    .data!;

void main() {
  group('person profile (D-35)', () {
    testWidgets("their owl: look, motto, vibes, subject and traits (D-44)", (
      tester,
    ) async {
      await _openPerson(tester, 'ara-dela-cruz');
      expect(
        find.text(PersonProfileScreen.owlTitleOf('Ara Dela Cruz')),
        findsOneWidget,
      );
      expect(
        find.text(MascotCard.mottoOf('Notes first, panic never.')),
        findsOneWidget,
      );
      expect(find.text('Night owl'), findsOneWidget);
      expect(find.text('Streak keeper'), findsOneWidget);
      expect(
        find.text(MascotCard.subjectOf('Database Management Systems')),
        findsOneWidget,
      );
      expect(find.text(MascotCard.customizeLabel), findsNothing);
    });

    testWidgets('someone who said nothing has the starter owl', (tester) async {
      await _openPerson(tester, 'kim-navarro');
      expect(find.text(MascotCard.emptyLine), findsOneWidget);
    });

    testWidgets('header, counts, Following, tiles and shared work', (
      tester,
    ) async {
      await _openPerson(tester, araMatiasId);
      expect(find.text(PersonProfileScreen.title), findsOneWidget);
      expect(find.text('Ara Matias'), findsOneWidget);
      expect(find.text('@ara.m · BSCS 3A · CSU'), findsOneWidget);
      expect(find.text('7 followers'), findsOneWidget);
      expect(find.text('3 following'), findsOneWidget);
      // She doesn't follow the student; the student follows her.
      expect(find.text(PersonProfileScreen.followsYouLabel), findsNothing);
      expect(_followLabel(tester, araMatiasId), FollowButton.followingLabel);
      expect(find.text('34 days'), findsOneWidget);
      expect(find.text(PersonProfileScreen.reviewersLabel), findsOneWidget);
      expect(find.text(PersonProfileScreen.quizzesLabel), findsOneWidget);
      expect(
        find.text(PersonProfileScreen.sectionTitleOf(SharedKind.reviewer)),
        findsOneWidget,
      );
      expect(
        find.text(PersonProfileScreen.sectionTitleOf(SharedKind.quiz)),
        findsNothing,
      );
      expect(find.text('Data Structures and Algorithms'), findsOneWidget);
      expect(find.text('18 pages\n24 likes · 3 comments'), findsOneWidget);
    });

    testWidgets("a friend's reviewers, quizzes and flashcards (D-43)", (
      tester,
    ) async {
      await _openPerson(tester, 'ara-dela-cruz');
      for (final kind in SharedKind.values) {
        await tester.scrollUntilVisible(
          find.text(PersonProfileScreen.sectionTitleOf(kind)),
          100,
          scrollable: find.byType(Scrollable).last,
        );
      }
      expect(
        find.text('4 pages · ITE13\n9 likes · 2 comments'),
        findsOneWidget,
      );
      expect(
        find.text('5 questions · ITE13\n6 likes · 1 comment'),
        findsOneWidget,
      );
      expect(find.text('6 cards\n3 likes · 0 comments'), findsOneWidget);
    });

    testWidgets('a shared row opens its link preview', (tester) async {
      await _openPerson(tester, rheaSantosId);
      expect(find.text('Week 3: Hardware'), findsOneWidget);
      expect(
        find.text('10 pages · ITE13\n31 likes · 0 comments'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('Week 1: Computer Basics'));
      expect(find.byType(SharedLinkScreen), findsOneWidget);
      expect(
        find.text(
          'Prof. Rhea Santos shared a reviewer: Week 1: Computer Basics',
        ),
        findsOneWidget,
      );
    });

    testWidgets('"Follows you" and nothing shared', (tester) async {
      await _openPerson(tester, 'kim-navarro');
      expect(find.byType(AppBadge), findsOneWidget);
      expect(find.text(PersonProfileScreen.followsYouLabel), findsOneWidget);
      expect(
        find.text(PersonProfileScreen.emptyOf('Kim Navarro')),
        findsOneWidget,
      );
    });

    testWidgets('Follow updates the button and the count', (tester) async {
      await _openPerson(tester, joshuaBeteId);
      expect(find.text('3 followers'), findsOneWidget);
      expect(_followLabel(tester, joshuaBeteId), FollowButton.followLabel);
      await _tapVisible(tester, find.byKey(FollowButton.keyOf(joshuaBeteId)));
      expect(_followLabel(tester, joshuaBeteId), FollowButton.followingLabel);
      expect(find.text('4 followers'), findsOneWidget);
      await _tapVisible(tester, find.byKey(FollowButton.keyOf(joshuaBeteId)));
      expect(find.text('3 followers'), findsOneWidget);
    });

    testWidgets('a failed follow shows the alert', (tester) async {
      await _openPerson(
        tester,
        joshuaBeteId,
        people: ScriptedPeople(failFollows: true),
      );
      await _tapVisible(tester, find.byKey(FollowButton.keyOf(joshuaBeteId)));
      expect(_followLabel(tester, joshuaBeteId), FollowButton.followLabel);
      expect(find.text("Couldn't follow Joshua Bete"), findsOneWidget);
      expect(find.text('3 followers'), findsOneWidget);
    });

    testWidgets('the counts open the lists', (tester) async {
      await _openPerson(tester, araMatiasId);
      expect(find.bySemanticsLabel(RegExp(r'^7 followers$')), findsOneWidget);
      await _tapVisible(tester, find.byKey(FollowCountsLine.followersKey));
      expect(stubOf('followers of $araMatiasId'), findsOneWidget);
    });

    testWidgets('"3 following" opens whom they follow', (tester) async {
      await _openPerson(tester, araMatiasId);
      await _tapVisible(tester, find.byKey(FollowCountsLine.followingKey));
      expect(stubOf('following of $araMatiasId'), findsOneWidget);
    });

    testWidgets("the student's own page has a note, no Follow", (tester) async {
      await _openPerson(tester, sampleUser.id);
      expect(find.text('Bryan'), findsOneWidget);
      expect(find.text(PersonProfileScreen.selfNote), findsOneWidget);
      expect(find.byType(FollowButton), findsNothing);
      expect(find.text(PersonProfileScreen.followsYouLabel), findsNothing);
    });

    testWidgets('a failed load retries', (tester) async {
      await _openPerson(
        tester,
        araMatiasId,
        people: ScriptedPeople(failures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Ara Matias'), findsOneWidget);
    });

    testWidgets('an unknown person is an error', (tester) async {
      await _openPerson(tester, 'nobody');
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('empty scenario: no counts, nothing shared', (tester) async {
      await _openPerson(tester, araMatiasId, config: _empty);
      expect(find.text('0 followers'), findsOneWidget);
      expect(find.text('0 following'), findsOneWidget);
      expect(
        find.text(PersonProfileScreen.emptyOf('Ara Matias')),
        findsOneWidget,
      );
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(428, 926), 1.0),
    ]) {
      testWidgets('no overflow at $size ×$scale', (tester) async {
        await _openPerson(tester, rheaSantosId, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('copy', () {
    const work = SharedWork(
      ownerId: 'a',
      kind: SharedKind.quiz,
      itemId: 'q',
      title: 'Q',
      code: 'X',
      itemCount: 1,
    );
    expect(PersonProfileScreen.workLineOf(work), '1 question');
    expect(
      PersonProfileScreen.workLineOf(work.copyWith(classCode: 'ITE13')),
      '1 question · ITE13',
    );
    expect(
      PersonProfileScreen.detailLineOf(
        const PublicProfile(
          person: PersonBrief(id: 'a', name: 'A', handle: '@a'),
        ),
      ),
      '@a',
    );
  });
}
