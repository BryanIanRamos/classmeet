import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/navigation/app_tabs.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/features/friends/presentation/screens/follow_list_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_button.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_counts_line.dart';
import 'package:classmeet/features/friends/presentation/widgets/person_follow_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

Future<void> _openList(
  WidgetTester tester,
  String route, {
  ScriptedPeople? people,
  Size size = const Size(428, 926),
  double textScale = 1,
}) => pumpFriends(
  tester,
  open: route,
  realPerson: true,
  realLists: true,
  people: people,
  size: size,
  textScale: textScale,
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The Follow button's label for [personId], or null without one.
String? _followLabel(WidgetTester tester, String personId) {
  final button = find.byKey(FollowButton.keyOf(personId));
  if (button.evaluate().isEmpty) return null;
  return tester
      .widget<Text>(
        find.descendant(of: button, matching: find.byType(Text)).first,
      )
      .data;
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(AppTabs), matching: find.text(label));

void main() {
  group('follow lists (D-35)', () {
    testWidgets('followers: the student first, then by name', (tester) async {
      await _openList(tester, Routes.personFollowers(araMatiasId));
      expect(find.text('Ara Matias'), findsOneWidget);
      expect(_tab(FollowList.followers.label), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      final names = [
        'Bryan',
        'Ara Dela Cruz',
        'Carla Mendoza',
        'Joshua Bete',
        'Kim Navarro',
        'Miguel Tan',
        'Paolo Reyes',
      ];
      final tops = [
        for (final name in names) tester.getTopLeft(find.text(name)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(find.text(PersonFollowRow.youLabel), findsOneWidget);
      expect(_followLabel(tester, sampleUser.id), isNull);
      expect(
        _followLabel(tester, 'ara-dela-cruz'),
        FollowButton.followingLabel,
      );
      expect(_followLabel(tester, 'carla-mendoza'), FollowButton.followLabel);
      expect(find.text('@kim.n · BSIT 2A · CSU'), findsOneWidget);
    });

    testWidgets('the Following tab switches in place', (tester) async {
      await _openList(tester, Routes.personFollowers(araMatiasId));
      await _tapVisible(tester, _tab(FollowList.following.label));
      expect(find.text('Leo Santos'), findsOneWidget);
      expect(find.text('Kim Navarro'), findsNothing);
      expect(_followLabel(tester, rheaSantosId), FollowButton.followingLabel);
      expect(_followLabel(tester, joshuaBeteId), FollowButton.followLabel);
    });

    testWidgets('follow whom they follow', (tester) async {
      final people = ScriptedPeople();
      await _openList(
        tester,
        Routes.personFollowing(araMatiasId),
        people: people,
      );
      await _tapVisible(tester, find.byKey(FollowButton.keyOf('leo-santos')));
      expect(_followLabel(tester, 'leo-santos'), FollowButton.followingLabel);
      expect(await people.fetchFollowingIds(), contains('leo-santos'));
    });

    testWidgets('a row opens that person, and their lists go on', (
      tester,
    ) async {
      await _openList(tester, Routes.personFollowing(araMatiasId));
      await _tapVisible(
        tester,
        find.byKey(PersonFollowRow.personKeyOf(joshuaBeteId)),
      );
      expect(find.byType(PersonProfileScreen), findsOneWidget);
      expect(find.text('@joshua.b · BSIT 3B · CSU'), findsOneWidget);
      await _tapVisible(tester, find.byKey(FollowCountsLine.followingKey));
      expect(find.text('Joshua Bete'), findsWidgets);
      expect(find.text('Carla Mendoza'), findsOneWidget);
    });

    testWidgets("the student's own row opens PP1", (tester) async {
      await _openList(tester, Routes.personFollowers(araMatiasId));
      await _tapVisible(
        tester,
        find.byKey(PersonFollowRow.personKeyOf(sampleUser.id)),
      );
      expect(stubOf('profile'), findsOneWidget);
    });

    testWidgets('an empty list says so', (tester) async {
      await _openList(tester, Routes.personFollowing(rheaSantosId));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(FollowList.following.emptyTitle), findsOneWidget);
    });

    testWidgets('a failed list retries', (tester) async {
      await _openList(
        tester,
        Routes.personFollowers(araMatiasId),
        people: ScriptedPeople(listFailures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Carla Mendoza'), findsOneWidget);
    });

    testWidgets('a failed follow shows the alert above the list', (
      tester,
    ) async {
      await _openList(
        tester,
        Routes.personFollowing(araMatiasId),
        people: ScriptedPeople(failFollows: true),
      );
      await _tapVisible(tester, find.byKey(FollowButton.keyOf('leo-santos')));
      expect(find.text("Couldn't follow Leo Santos"), findsOneWidget);
      expect(_followLabel(tester, 'leo-santos'), FollowButton.followLabel);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(428, 926), 1.0),
    ]) {
      testWidgets('no overflow at $size ×$scale', (tester) async {
        await _openList(
          tester,
          Routes.personFollowers(araMatiasId),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
