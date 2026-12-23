import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/group_samples.dart';
import 'package:classmeet/data/models/groups.dart';
import 'package:classmeet/features/friends/application/group_providers.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/group_room_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/group_thread_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/groups_tab.dart';
import 'package:classmeet/features/friends/presentation/widgets/text_entry_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
final _groups = Routes.friendsTab(FriendsScreen.groupsTab);
final _squad = Routes.groupRoom(ite13SquadId);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(TextEntrySheet<StudyGroup>).hitTestable(),
      matching: find.byType(EditableText),
    ),
    text,
  );
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('CF11 Groups', () {
    testWidgets('create, join and your groups', (tester) async {
      await pumpFriends(tester, open: _groups);
      expect(find.byType(GroupsTab), findsOneWidget);
      expect(find.text(GroupsTab.createLabel), findsOneWidget);
      expect(find.text(GroupsTab.joinLabel), findsOneWidget);
      expect(find.text(GroupsTab.groupsTitle), findsOneWidget);
      for (final (name, line) in [
        ('ITE 13 Review Squad', '5 members · 2 new threads'),
        ('CSC 120 Lab Buddies', '8 members · battle tonight'),
        ('Purposive Comm', '4 members'),
      ]) {
        expect(find.text(name), findsOneWidget);
        expect(find.text(line), findsOneWidget);
      }
    });

    testWidgets('a group opens its room', (tester) async {
      await pumpFriends(tester, open: _groups);
      await tester.tap(find.byKey(GroupsTab.rowKeyOf(ite13SquadId)));
      await tester.pumpAndSettle();
      expect(find.byType(GroupRoomScreen), findsOneWidget);
      expect(find.text('Topic split for Midterms'), findsOneWidget);
    });

    testWidgets('Create group names it, opens it and lists it', (tester) async {
      final router = await pumpFriends(tester, open: _groups);
      await tester.tap(find.text(GroupsTab.createLabel));
      await tester.pumpAndSettle();
      expect(find.text(GroupsTab.nameLabel), findsOneWidget);
      await _type(tester, 'Study Crew');
      await tester.tap(find.byKey(TextEntrySheet.actionKey));
      await tester.pumpAndSettle();
      expect(find.byType(GroupRoomScreen), findsOneWidget);
      expect(find.text('Study Crew'), findsOneWidget);
      expect(find.text(GroupRoomScreen.noThreadsTitle), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Study Crew'), findsOneWidget);
      expect(find.text('1 member'), findsOneWidget);
    });

    testWidgets('Join with code: an unknown code, then the sample', (
      tester,
    ) async {
      await pumpFriends(tester, open: _groups);
      await tester.tap(find.text(GroupsTab.joinLabel));
      await tester.pumpAndSettle();
      await _type(tester, 'NOPE-0000');
      await tester.tap(find.byKey(TextEntrySheet.actionKey));
      await tester.pumpAndSettle();
      expect(find.text(GroupsTab.joinFailed), findsOneWidget);
      final field = tester.widget<AppTextField>(
        find.descendant(
          of: find.byType(TextEntrySheet<StudyGroup>),
          matching: find.byType(AppTextField),
        ),
      );
      expect(field.status, AppTextFieldStatus.error);
      await tester.tap(find.text(GroupsTab.sampleLabel));
      await tester.pump();
      expect(find.text(GroupsTab.joinFailed), findsNothing);
      await tester.tap(find.byKey(TextEntrySheet.actionKey));
      await tester.pumpAndSettle();
      expect(find.byType(GroupRoomScreen), findsOneWidget);
      expect(find.text('DS Study Circle'), findsOneWidget);
    });

    testWidgets('no groups: the buttons and an empty state', (tester) async {
      await pumpFriends(tester, open: _groups, config: _empty);
      expect(find.text(GroupsTab.emptyTitle), findsOneWidget);
      expect(find.text(GroupsTab.createLabel), findsOneWidget);
      expect(find.text(GroupsTab.groupsTitle), findsNothing);
    });

    testWidgets('a failed load retries', (tester) async {
      await pumpFriends(
        tester,
        open: _groups,
        groups: ScriptedGroups(failures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Purposive Comm'), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: _groups,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('CF12 Group room', () {
    testWidgets('the split, the threads and New thread', (tester) async {
      await pumpFriends(tester, open: _squad);
      expect(find.text('ITE 13 Review Squad'), findsOneWidget);
      for (final tab in RoomTab.values) {
        expect(find.byKey(GroupRoomScreen.tabKeyOf(tab)), findsOneWidget);
      }
      for (final (topic, who) in [
        ('Week 1 to 2', 'Ara'),
        ('Week 3', 'Eya'),
        ('Week 4', 'Joshua'),
        ('Week 5', 'You'),
      ]) {
        expect(find.text(topic), findsOneWidget);
        expect(find.text(who), findsOneWidget);
      }
      expect(find.text(GroupRoomScreen.threadsTitle), findsWidgets);
      for (final (title, line) in [
        ('Who has the Week 3 slides?', 'Eya · 3 replies · 1h'),
        ('Battle Friday 8 PM?', 'Joshua · 6 replies · 3h'),
        ('Hard question: binary of 13', 'Ara · 4 replies · 1d'),
      ]) {
        expect(find.text(title), findsOneWidget);
        expect(find.text(line), findsOneWidget);
      }
      expect(find.text(GroupRoomScreen.viewAllLabel), findsNothing);
      expect(find.text(GroupRoomScreen.newThreadLabel), findsOneWidget);
    });

    testWidgets('Files open the reader; Battles the lobby', (tester) async {
      final router = await pumpFriends(tester, open: _squad);
      await tester.tap(find.byKey(GroupRoomScreen.tabKeyOf(RoomTab.files)));
      await tester.pumpAndSettle();
      expect(find.text(GroupRoomScreen.newThreadLabel), findsNothing);
      expect(find.text('Week 3: Hardware slides'), findsOneWidget);
      expect(find.text('Ara · 4h'), findsOneWidget);
      expect(find.text('Joshua · 3d'), findsOneWidget);
      await tester.tap(find.text('Week 3: Hardware slides'));
      await tester.pumpAndSettle();
      expect(stubOf('reader week-3'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GroupRoomScreen.tabKeyOf(RoomTab.battles)));
      await tester.pumpAndSettle();
      expect(find.text('ITE 13 · Week 1 to 4'), findsOneWidget);
      expect(find.text('Tomorrow · 8:00 PM'), findsOneWidget);
      await tester.tap(find.text('ITE 13 · Week 1 to 4'));
      await tester.pumpAndSettle();
      expect(stubOf('battle $sampleBattleLobbyId'), findsOneWidget);
    });

    testWidgets('a thread shows its messages and takes a reply', (
      tester,
    ) async {
      await pumpFriends(tester, open: _squad);
      await tester.tap(find.text('Who has the Week 3 slides?'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupThreadScreen), findsOneWidget);
      expect(find.text('I have them, uploading to Files now.'), findsOneWidget);
      expect(find.text('Ara · 4h'), findsOneWidget);
      expect(find.text('You · 1h'), findsOneWidget);
      expect(find.text('ITE 13 Review Squad'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'See you Friday.');
      await tester.pump();
      await tester.tap(find.byKey(GroupThreadScreen.sendKey));
      await tester.pumpAndSettle();
      expect(find.text('See you Friday.'), findsOneWidget);
      expect(find.text('You · now'), findsOneWidget);
    });

    testWidgets('a failed reply keeps the text under an alert', (tester) async {
      await pumpFriends(
        tester,
        open: Routes.groupThread(ite13SquadId, 'thread-binary-13'),
        groups: ScriptedGroups(failPosts: true),
      );
      await tester.enterText(find.byType(EditableText), 'Got it.');
      await tester.pump();
      await tester.tap(find.byKey(GroupThreadScreen.sendKey));
      await tester.pumpAndSettle();
      expect(find.text(GroupThreadScreen.sendFailed), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, 'Got it.');
    });

    testWidgets('New thread opens it; past three, View all shows them', (
      tester,
    ) async {
      final router = await pumpFriends(tester, open: _squad);
      await _tap(tester, find.text(GroupRoomScreen.newThreadLabel));
      expect(find.text(GroupRoomScreen.newThreadField), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(TextEntrySheet<GroupThread>),
          matching: find.byType(EditableText),
        ),
        'Who has the Week 5 notes?',
      );
      await tester.pump();
      await tester.tap(find.byKey(TextEntrySheet.actionKey));
      await tester.pumpAndSettle();
      expect(find.byType(GroupThreadScreen), findsOneWidget);
      expect(find.text('Who has the Week 5 notes?'), findsWidgets);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Who has the Week 5 notes?'), findsOneWidget);
      expect(find.text('Hard question: binary of 13'), findsNothing);
      await _tap(tester, find.text(GroupRoomScreen.viewAllLabel));
      expect(find.text('Hard question: binary of 13'), findsOneWidget);
      expect(find.text(GroupRoomScreen.viewAllLabel), findsNothing);
    });

    testWidgets('a group with nothing yet', (tester) async {
      await pumpFriends(tester, open: Routes.groupRoom('purposive-comm'));
      expect(find.text('Purposive Comm'), findsOneWidget);
      expect(find.text('Topic split for Midterms'), findsNothing);
      expect(find.text(GroupRoomScreen.noThreadsTitle), findsOneWidget);
      await tester.tap(find.byKey(GroupRoomScreen.tabKeyOf(RoomTab.files)));
      await tester.pumpAndSettle();
      expect(find.text(GroupRoomScreen.noFilesTitle), findsOneWidget);
      await tester.tap(find.byKey(GroupRoomScreen.tabKeyOf(RoomTab.battles)));
      await tester.pumpAndSettle();
      expect(find.text(GroupRoomScreen.noBattlesTitle), findsOneWidget);
    });

    testWidgets('a failed room retries', (tester) async {
      await pumpFriends(
        tester,
        open: _squad,
        groups: ScriptedGroups(roomFailures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Topic split for Midterms'), findsOneWidget);
    });

    testWidgets('room and thread fit 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: _squad,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Battle Friday 8 PM?'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GroupThreadScreen), findsOneWidget);
    });

    test('lines', () {
      final now = DateTime(2026, 11, 26, 9, 41);
      expect(shortAgoOf(now, now), 'now');
      expect(shortAgoOf(now.subtract(const Duration(minutes: 5)), now), '5m');
      expect(shortAgoOf(now.subtract(const Duration(days: 9)), now), '1w');
      expect(groupLineOf(sampleGroups.last), '4 members');
      expect(
        groupLineOf(const StudyGroup(id: 'g', name: 'G', code: 'C')),
        '1 member',
      );
      GroupBattle at(DateTime t) =>
          GroupBattle(lobbyId: 'l', title: 'T', startsAt: t);
      expect(
        battleLineOf(at(DateTime(2026, 11, 26, 20)), now),
        'Today · 8:00 PM',
      );
      expect(
        battleLineOf(at(DateTime(2026, 12, 1, 18, 30)), now),
        'Tue, Dec 1 · 6:30 PM',
      );
    });
  });
}
