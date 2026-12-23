import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/friends.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friend_requests_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/friend_code_sheet.dart';
import 'package:classmeet/features/friends/presentation/widgets/friends_tab.dart';
import 'package:classmeet/features/friends/presentation/widgets/person_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_code_scanner.dart';
import 'friends_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);

/// The button inside the row with [key].
AppButton _buttonIn(WidgetTester tester, Key key) => tester.widget<AppButton>(
  find.descendant(of: find.byKey(key), matching: find.byType(AppButton)),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).last);

void main() {
  group('CF8 Friends', () {
    testWidgets('requests, studying now, the others and the invite', (
      tester,
    ) async {
      await pumpFriends(tester);
      // The heading and the chip.
      expect(find.text(FriendsScreen.title), findsNWidgets(2));
      final chip = tester.widget<AppChip>(
        find.byKey(FriendsScreen.tabKeyOf(FriendsScreen.friendsTab)),
      );
      expect(chip.selected, isTrue);
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Shared with me'), findsOneWidget);
      expect(find.text(FriendsTab.searchPlaceholder), findsOneWidget);
      expect(find.text('Friend requests (2)'), findsOneWidget);
      expect(find.text('Mika Ramos, Leo Santos'), findsOneWidget);
      expect(find.text(FriendsTab.studyingTitle), findsOneWidget);
      expect(find.text('Ara Dela Cruz'), findsOneWidget);
      expect(find.text('Reviewing ITE 13 · 12-day streak'), findsOneWidget);
      expect(find.text('Playing Reviewer Quest · Chapter 2'), findsOneWidget);
      expect(find.text('Finished the Week 3 topic'), findsOneWidget);
      expect(find.text(FriendsTab.challengeLabel), findsNWidgets(2));
      expect(find.text(FriendsTab.cheerLabel), findsOneWidget);
      await _scrollTo(tester, find.text(FriendsTab.inviteLabel));
      expect(find.text(FriendsTab.othersTitle), findsOneWidget);
      expect(find.text('Jomar Villanueva'), findsOneWidget);
      expect(find.text('Studied yesterday'), findsOneWidget);
      expect(find.text(FriendsTab.inviteTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search filters by name', (tester) async {
      await pumpFriends(tester);
      await tester.enterText(find.byType(TextField), 'eya');
      await tester.pumpAndSettle();
      expect(find.text('Eya Santos'), findsOneWidget);
      expect(find.text('Ara Dela Cruz'), findsNothing);
      expect(find.text(FriendsTab.othersTitle), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(FriendsTab.noMatchTitle), findsOneWidget);
    });

    testWidgets('cheer sticks; a failed cheer comes back', (tester) async {
      final friends = ScriptedFriends();
      await pumpFriends(tester, friends: friends);
      await tester.tap(find.text(FriendsTab.cheerLabel));
      await tester.pumpAndSettle();
      final eya = FriendsTab.rowKeyOf('eya-santos');
      expect(_buttonIn(tester, eya).label, FriendsTab.cheeredLabel);
      expect(_buttonIn(tester, eya).onPressed, isNull);
      final saved = (await friends.fetchFriends()).firstWhere(
        (f) => f.id == 'eya-santos',
      );
      expect(saved.cheered, isTrue);

      await pumpFriends(tester, friends: ScriptedFriends(failCheers: true));
      await tester.tap(find.text(FriendsTab.cheerLabel));
      await tester.pumpAndSettle();
      expect(find.text(FriendsTab.cheerFailed), findsOneWidget);
      expect(find.text(FriendsTab.cheerLabel), findsOneWidget);
    });

    testWidgets('Challenge opens a lobby; a failure says so', (tester) async {
      await pumpFriends(tester);
      await tester.tap(find.text(FriendsTab.challengeLabel).first);
      await tester.pumpAndSettle();
      expect(stubOf('battle battle-challenge-3'), findsOneWidget);

      await pumpFriends(tester, groups: ScriptedGroups(failChallenges: true));
      await tester.tap(find.text(FriendsTab.challengeLabel).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(FriendsTab.challengeFailed), findsOneWidget);
    });

    testWidgets('a friend, a request and a classmate open profiles (D-43)', (
      tester,
    ) async {
      await pumpFriends(tester);
      await _scrollTo(tester, find.byKey(PersonRow.tapKeyOf('ara-dela-cruz')));
      await tester.tap(find.byKey(PersonRow.tapKeyOf('ara-dela-cruz')));
      await tester.pumpAndSettle();
      expect(stubOf('person ara-dela-cruz'), findsOneWidget);

      await pumpFriends(tester, open: Routes.friendRequests);
      await tester.tap(find.byKey(PersonRow.tapKeyOf('mika-ramos')));
      await tester.pumpAndSettle();
      expect(stubOf('person mika-ramos'), findsOneWidget);

      await pumpFriends(tester, open: Routes.addFriend);
      await tester.tap(find.byKey(PersonRow.tapKeyOf('kim-navarro')));
      await tester.pumpAndSettle();
      expect(stubOf('person kim-navarro'), findsOneWidget);
    });

    testWidgets("the row's action stays its own", (tester) async {
      await pumpFriends(tester, open: Routes.friendRequests);
      await tester.tap(find.text(FriendRequestsScreen.acceptLabel).first);
      await tester.pumpAndSettle();
      expect(stubOf('person mika-ramos'), findsNothing);
      expect(find.text(FriendRequestsScreen.title), findsOneWidget);
    });

    testWidgets('requests: accept and decline, then back', (tester) async {
      await pumpFriends(tester);
      await tester.tap(find.text('Friend requests (2)'));
      await tester.pumpAndSettle();
      expect(find.text(FriendRequestsScreen.title), findsOneWidget);
      expect(find.text('BSIT 1 · 3 mutual friends'), findsOneWidget);
      await tester.tap(find.text(FriendRequestsScreen.acceptLabel).first);
      await tester.pumpAndSettle();
      expect(find.text('Mika Ramos'), findsNothing);
      await tester.tap(find.text(FriendRequestsScreen.declineLabel));
      await tester.pumpAndSettle();
      expect(find.text(FriendRequestsScreen.emptyTitle), findsOneWidget);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.textContaining('Friend requests'), findsNothing);
      await _scrollTo(tester, find.text('Mika Ramos'));
      expect(find.text('New friend'), findsOneWidget);
    });

    testWidgets('a failed answer keeps the request', (tester) async {
      await pumpFriends(
        tester,
        open: Routes.friendRequests,
        friends: ScriptedFriends(failAnswers: true),
      );
      await tester.tap(find.text(FriendRequestsScreen.acceptLabel).first);
      await tester.pumpAndSettle();
      expect(find.text(FriendRequestsScreen.failedTitle), findsOneWidget);
      expect(find.text('Mika Ramos'), findsOneWidget);
    });

    testWidgets('Invite copies the code and says so', (tester) async {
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
      await pumpFriends(tester);
      await _scrollTo(tester, find.text(FriendsTab.inviteLabel));
      await tester.tap(find.text(FriendsTab.inviteLabel));
      await tester.pumpAndSettle();
      expect(
        copied,
        'Study with me on ClassMeet! Add me with my friend code @bryan.',
      );
      expect(find.text(FriendsTab.copiedNote), findsOneWidget);
    });

    testWidgets('the header opens Add friend; chips change the list', (
      tester,
    ) async {
      await pumpFriends(tester);
      // The header action (the requests row has the glyph too).
      await tester.tap(find.byIcon(AppIcons.userPlus).first);
      await tester.pumpAndSettle();
      expect(find.text(AddFriendScreen.title), findsOneWidget);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(FriendsScreen.tabKeyOf(FriendsScreen.groupsTab)),
      );
      await tester.pumpAndSettle();
      final groups = tester.widget<AppChip>(
        find.byKey(FriendsScreen.tabKeyOf(FriendsScreen.groupsTab)),
      );
      expect(groups.selected, isTrue);
      expect(find.byType(FriendsTab), findsNothing);
    });

    testWidgets('no friends: empty with Add friend, no requests row', (
      tester,
    ) async {
      await pumpFriends(tester, config: _empty);
      expect(find.text(FriendsTab.emptyTitle), findsOneWidget);
      expect(find.textContaining('Friend requests'), findsNothing);
      await tester.tap(find.text(FriendsTab.addFriendLabel));
      await tester.pumpAndSettle();
      expect(find.text(AddFriendScreen.title), findsOneWidget);
    });

    testWidgets('an error retries', (tester) async {
      await pumpFriends(tester, friends: ScriptedFriends(failures: 1));
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Ara Dela Cruz'), findsOneWidget);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpFriends(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await pumpFriends(tester, size: const Size(360, 640), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  });

  group('CF9 Add friend', () {
    testWidgets('code, scan, search, the class and the toggle', (tester) async {
      await pumpFriends(tester, open: Routes.addFriend);
      expect(find.text(AddFriendScreen.title), findsOneWidget);
      expect(find.text('Your code: @bryan'), findsOneWidget);
      expect(find.text(AddFriendScreen.scanLabel), findsOneWidget);
      expect(find.text(AddFriendScreen.searchPlaceholder), findsOneWidget);
      expect(find.text('From your class (ITE 13)'), findsOneWidget);
      expect(find.text('Kim Navarro'), findsOneWidget);
      expect(find.text('BSIT 2A · 3 mutual friends'), findsOneWidget);
      expect(find.text('Miguel Tan'), findsOneWidget);
      expect(find.text(AddFriendScreen.addLabel), findsNWidgets(2));
      expect(find.text(AddFriendScreen.openTitle), findsOneWidget);
      expect(find.text(AddFriendScreen.openNote), findsOneWidget);
      expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Add turns to Requested; a failure says so', (tester) async {
      await pumpFriends(tester, open: Routes.addFriend);
      await tester.tap(find.text(AddFriendScreen.addLabel).first);
      await tester.pumpAndSettle();
      final kim = AddFriendScreen.rowKeyOf('kim-navarro');
      expect(_buttonIn(tester, kim).label, AddFriendScreen.requestedLabel);
      expect(_buttonIn(tester, kim).onPressed, isNull);

      await pumpFriends(
        tester,
        open: Routes.addFriend,
        friends: ScriptedFriends(failRequests: true),
      );
      await tester.tap(find.text(AddFriendScreen.addLabel).first);
      await tester.pumpAndSettle();
      expect(find.text(AddFriendScreen.failedTitle), findsOneWidget);
      expect(find.text(AddFriendScreen.addLabel), findsNWidgets(2));
    });

    testWidgets('search by username', (tester) async {
      await pumpFriends(tester, open: Routes.addFriend);
      await tester.enterText(find.byType(TextField), '@paolo');
      await tester.pumpAndSettle();
      expect(find.text(AddFriendScreen.resultsTitle), findsOneWidget);
      expect(find.text('Paolo Reyes'), findsOneWidget);
      expect(find.text('Kim Navarro'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(AddFriendScreen.noResultsTitle), findsOneWidget);
    });

    testWidgets('the code sheet: unknown, then the sample code', (
      tester,
    ) async {
      await pumpFriends(tester, open: Routes.addFriend);
      await tester.tap(find.text(AddFriendScreen.scanLabel));
      await tester.pumpAndSettle();
      expect(find.text(FriendCodeSheet.title), findsOneWidget);
      final field = find.descendant(
        of: find.byType(FriendCodeSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, '@nobody');
      await tester.pump();
      await tester.tap(find.text(FriendCodeSheet.findLabel));
      await tester.pumpAndSettle();
      expect(find.text(FriendCodeSheet.unknownCode), findsOneWidget);
      await tester.tap(find.text(FriendCodeSheet.sampleLabel));
      await tester.pump();
      await tester.tap(find.text(FriendCodeSheet.findLabel));
      await tester.pumpAndSettle();
      expect(find.byType(FriendCodeSheet), findsNothing);
      expect(find.text(AddFriendScreen.foundTitle), findsOneWidget);
      expect(find.text('Carla Mendoza'), findsOneWidget);
    });

    group('the code sheet with a camera', () {
      Future<FakeCodeScanner> openSheet(
        WidgetTester tester, {
        ScriptedFriends? friends,
        Size size = const Size(428, 926),
        double textScale = 1,
      }) async {
        final camera = FakeCodeScanner();
        await pumpFriends(
          tester,
          open: Routes.addFriend,
          friends: friends,
          size: size,
          textScale: textScale,
          overrides: [codeScannerProvider.overrideWithValue(camera)],
        );
        await tester.tap(find.text(AddFriendScreen.scanLabel));
        await tester.pumpAndSettle();
        return camera;
      }

      testWidgets('the camera sits above the field', (tester) async {
        await openSheet(tester);
        expect(fakePreview, findsOneWidget);
        final camera = tester.getRect(fakePreview);
        final field = tester.getRect(
          find.descendant(
            of: find.byType(FriendCodeSheet),
            matching: find.byType(TextField),
          ),
        );
        expect(camera.height, FriendCodeSheet.cameraHeight);
        expect(camera.bottom, lessThan(field.top));
        expect(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'Camera viewfinder',
          ),
          findsOneWidget,
        );
      });

      testWidgets('fits at 360 with large text', (tester) async {
        await openSheet(tester, size: const Size(360, 640), textScale: 1.3);
        expect(fakePreview, findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a read code finds the friend', (tester) async {
        final camera = await openSheet(tester);
        camera.read('classmeet://add?code=@carla.m');
        await tester.pumpAndSettle();
        expect(find.byType(FriendCodeSheet), findsNothing);
        expect(find.text(AddFriendScreen.foundTitle), findsOneWidget);
        expect(find.text('Carla Mendoza'), findsOneWidget);
      });

      testWidgets('an unknown code is looked up once while it stays in view', (
        tester,
      ) async {
        final friends = _CountingFriends();
        final camera = await openSheet(tester, friends: friends);
        camera.read('@nobody');
        await tester.pumpAndSettle();
        camera.read('@nobody');
        await tester.pumpAndSettle();
        expect(friends.codes, ['@nobody']);
        expect(find.text(FriendCodeSheet.unknownCode), findsOneWidget);
        expect(find.text('@nobody'), findsOneWidget);

        camera.read('@carla.m');
        await tester.pumpAndSettle();
        expect(friends.codes, ['@nobody', '@carla.m']);
        expect(find.text('Carla Mendoza'), findsOneWidget);
      });

      testWidgets('a camera that cannot start leaves the field', (
        tester,
      ) async {
        final camera = await openSheet(tester);
        camera.fail();
        await tester.pump();
        expect(fakePreview, findsNothing);
        expect(
          find.descendant(
            of: find.byType(FriendCodeSheet),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('the toggle saves', (tester) async {
      final friends = ScriptedFriends();
      await pumpFriends(tester, open: Routes.addFriend, friends: friends);
      await _scrollTo(tester, find.byType(AppToggle));
      await tester.tap(find.byType(AppToggle));
      await tester.pumpAndSettle();
      expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isTrue);
      expect(await friends.fetchOpenRequests(), isTrue);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpFriends(
        tester,
        open: Routes.addFriend,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await pumpFriends(
        tester,
        open: Routes.addFriend,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

/// Records the codes looked up.
class _CountingFriends extends ScriptedFriends {
  final codes = <String>[];

  @override
  Future<PersonSuggestion> findByCode(String code) {
    codes.add(code);
    return super.findByCode(code);
  }
}
