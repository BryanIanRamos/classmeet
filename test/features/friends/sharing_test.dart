import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/people.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/features/friends/application/sharing_providers.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/share_sheet.dart';
import 'package:classmeet/features/friends/presentation/widgets/shared_tab.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'friends_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
final _shared = Routes.friendsTab(FriendsScreen.sharedTab);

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

/// Opens the setup of [quizId] and its share sheet.
Future<void> _openSheet(
  WidgetTester tester, {
  String quizId = sampleQuizId,
  ScriptedSharing? sharing,
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  await pumpFriends(
    tester,
    open: Routes.quizSetup(quizId),
    realSetup: true,
    sharing: sharing,
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.byKey(QuizSetupScreen.shareKey));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _selected(WidgetTester tester, Key key) =>
    tester.widget<AppChip>(find.byKey(key)).selected;

void main() {
  group('CF10 Shared with me', () {
    testWidgets('lists what was shared, newest first', (tester) async {
      await pumpFriends(tester, open: _shared);
      expect(find.byType(SharedTab), findsOneWidget);
      expect(
        _selected(tester, FriendsScreen.tabKeyOf(FriendsScreen.sharedTab)),
        isTrue,
      );
      expect(_selected(tester, SharedTab.kindKeyOf(null)), isTrue);
      for (final kind in SharedKind.values) {
        expect(find.byKey(SharedTab.kindKeyOf(kind)), findsOneWidget);
      }
      for (final (title, line) in [
        ('Challenge: beat 18/20', 'From Joshua · ITE 13 Week 3 · 2 days left'),
        ('DS Midterm Practice', 'Quiz from Ara · 40 items'),
        ('Week 3: Hardware', 'Reviewer from ITE 13 class'),
        ('Calculus key terms', 'Flashcards from Eya · can copy'),
        ('Purposive Comm notes', 'Reviewer from Mika · view only'),
      ]) {
        expect(find.text(title), findsOneWidget);
        expect(find.text(line), findsOneWidget);
      }
      final top = tester.getTopLeft(find.text('Challenge: beat 18/20')).dy;
      final next = tester.getTopLeft(find.text('DS Midterm Practice')).dy;
      expect(top, lessThan(next));
    });

    testWidgets('the kind chips filter the list', (tester) async {
      await pumpFriends(tester, open: _shared);
      await tester.tap(find.byKey(SharedTab.kindKeyOf(SharedKind.reviewer)));
      await tester.pumpAndSettle();
      expect(find.text('Week 3: Hardware'), findsOneWidget);
      expect(find.text('Purposive Comm notes'), findsOneWidget);
      expect(find.text('DS Midterm Practice'), findsNothing);
      await tester.tap(find.byKey(SharedTab.kindKeyOf(SharedKind.flashcards)));
      await tester.pumpAndSettle();
      expect(find.text('Calculus key terms'), findsOneWidget);
      expect(find.text('Week 3: Hardware'), findsNothing);
      await tester.tap(find.byKey(SharedTab.kindKeyOf(SharedKind.quiz)));
      await tester.pumpAndSettle();
      expect(find.text('Challenge: beat 18/20'), findsOneWidget);
      expect(find.text('DS Midterm Practice'), findsOneWidget);
      await tester.tap(find.byKey(SharedTab.kindKeyOf(null)));
      await tester.pumpAndSettle();
      expect(find.text('Calculus key terms'), findsOneWidget);
    });

    testWidgets('a challenge opens its quiz; a reviewer its page', (
      tester,
    ) async {
      final router = await pumpFriends(tester, open: _shared);
      await tester.tap(find.text('Challenge: beat 18/20'));
      await tester.pumpAndSettle();
      expect(stubOf('setup $sampleQuizId'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week 3: Hardware'));
      await tester.pumpAndSettle();
      expect(stubOf('reader week-3'), findsOneWidget);
    });

    testWidgets('an item not on this phone says so', (tester) async {
      await pumpFriends(tester, open: _shared);
      await tester.tap(find.text('DS Midterm Practice'));
      await tester.pumpAndSettle();
      expect(
        find.text('DS Midterm Practice isn’t on this phone yet'),
        findsOneWidget,
      );
      expect(find.text(SharedTab.notSavedMessage), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AppAlert),
          matching: find.byIcon(AppIcons.x),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('nothing shared yet', (tester) async {
      await pumpFriends(tester, open: _shared, config: _empty);
      expect(find.text(SharedTab.emptyTitle), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
    });

    testWidgets('a failed load retries', (tester) async {
      await pumpFriends(
        tester,
        open: _shared,
        sharing: ScriptedSharing(failures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Calculus key terms'), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: _shared,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SharedTab), findsOneWidget);
    });

    test('lines, titles and time left', () {
      final now = DateTime(2026, 11, 26, 9, 41);
      expect(timeLeftOf(now.add(const Duration(days: 2)), now), '2 days left');
      expect(timeLeftOf(DateTime(2026, 11, 27, 8), now), '1 day left');
      expect(timeLeftOf(DateTime(2026, 11, 26, 20), now), 'Ends today');
      expect(timeLeftOf(now, now), 'Ended');
      final items = sharedWithMeSample(now);
      expect(sharedTitleOf(items[1]), 'DS Midterm Practice');
      expect(sharedOfKind(items, SharedKind.reviewer), hasLength(2));
      expect(sharedOfKind(items, null), hasLength(5));
      expect(
        sharedLineOf(items[1].copyWith(access: ShareAccess.edit), now),
        'Quiz from Ara · 40 items',
      );
      expect(
        sharedLineOf(items[4].copyWith(access: ShareAccess.edit), now),
        'Reviewer from Mika · can edit',
      );
      expect(
        SharedTab.noneOfKindOf(SharedKind.flashcards),
        'No flashcards shared yet',
      );
    });
  });

  group('CF14 Share quiz', () {
    testWidgets('the quiz, who can access, the toggles and the targets', (
      tester,
    ) async {
      await _openSheet(tester);
      expect(find.text(ShareSheet.titleOf(SharedKind.quiz)), findsOneWidget);
      expect(find.text('ITE13 · 20 items · by Bryan'), findsOneWidget);
      expect(find.text(ShareSheet.accessTitle), findsOneWidget);
      expect(
        _selected(tester, ShareSheet.accessKeyOf(ShareAccess.link)),
        isTrue,
      );
      expect(
        _selected(tester, ShareSheet.accessKeyOf(ShareAccess.private)),
        isFalse,
      );
      expect(find.text(ShareSheet.rankingLabel), findsOneWidget);
      expect(find.text('Challenge mode: share my 17/20'), findsOneWidget);
      for (final key in [ShareSheet.rankingKey, ShareSheet.challengeKey]) {
        final toggle = tester.widget<AppToggle>(
          find.descendant(
            of: find.byKey(key),
            matching: find.byType(AppToggle),
          ),
        );
        expect(toggle.value, isTrue);
      }
      for (final label in [
        ShareSheet.messengerLabel,
        ShareSheet.copyLinkLabel,
        ShareSheet.qrLabel,
        ShareSheet.pdfLabel,
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text(ShareSheet.permissionNote), findsOneWidget);
    });

    testWidgets('Messenger and Copy link copy; QR and PDF say what they do', (
      tester,
    ) async {
      final copied = _catchCopies(tester);
      await _openSheet(tester);
      await _tapVisible(tester, find.byKey(ShareSheet.copyLinkKey));
      expect(copied(), 'classmeet.app/q/7HX2');
      expect(find.text(ShareSheet.linkCopiedNote), findsOneWidget);
      await _tapVisible(tester, find.byKey(ShareSheet.messengerKey));
      expect(
        copied(),
        'Try my quiz "Intro to Computing Quiz" on ClassMeet. Can you beat my '
        '17/20? classmeet.app/q/7HX2',
      );
      expect(find.text(ShareSheet.messageCopiedNote), findsOneWidget);
      await _tapVisible(tester, find.byKey(ShareSheet.qrKey));
      expect(
        find.text('Friends open it with code 7HX2 at classmeet.app/q/7HX2'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.byKey(ShareSheet.pdfKey));
      expect(find.text(ShareSheet.pdfNote), findsOneWidget);
    });

    testWidgets('Private saves and turns the link targets off', (tester) async {
      final copied = _catchCopies(tester);
      final sharing = ScriptedSharing();
      await _openSheet(tester, sharing: sharing);
      await _tapVisible(
        tester,
        find.byKey(ShareSheet.accessKeyOf(ShareAccess.private)),
      );
      expect(
        _selected(tester, ShareSheet.accessKeyOf(ShareAccess.private)),
        isTrue,
      );
      expect(
        (await sharing.fetchShareSettings(sampleQuizId)).access,
        ShareAccess.private,
      );
      expect(
        find.text(ShareSheet.privateNoteOf(SharedKind.quiz)),
        findsOneWidget,
      );
      expect(find.text(ShareSheet.previewLabel), findsNothing);
      await _tapVisible(tester, find.byKey(ShareSheet.copyLinkKey));
      expect(copied(), isNull);
      // Ranking still saves.
      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(ShareSheet.rankingKey),
          matching: find.byType(AppToggle),
        ),
      );
      expect(
        (await sharing.fetchShareSettings(sampleQuizId)).showRanking,
        isFalse,
      );
    });

    testWidgets('a failed save flips back under an alert', (tester) async {
      await _openSheet(tester, sharing: ScriptedSharing(failSaves: true));
      await _tapVisible(
        tester,
        find.byKey(ShareSheet.accessKeyOf(ShareAccess.copy)),
      );
      expect(
        _selected(tester, ShareSheet.accessKeyOf(ShareAccess.link)),
        isTrue,
      );
      expect(find.text(ShareSheet.saveFailed), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
    });

    testWidgets('a quiz never played can’t challenge; private by default', (
      tester,
    ) async {
      await _openSheet(tester, quizId: numberSystemsQuizId);
      expect(find.text(ShareSheet.challengeOffLabel), findsOneWidget);
      expect(find.text(ShareSheet.challengeOffNote), findsOneWidget);
      final toggle = tester.widget<AppToggle>(
        find.descendant(
          of: find.byKey(ShareSheet.challengeKey),
          matching: find.byType(AppToggle),
        ),
      );
      expect(toggle.onChanged, isNull);
      expect(toggle.value, isFalse);
      expect(
        find.text(ShareSheet.privateNoteOf(SharedKind.quiz)),
        findsOneWidget,
      );
    });

    testWidgets('See what friends see opens the link preview', (tester) async {
      await _openSheet(tester);
      await _tapVisible(tester, find.text(ShareSheet.previewLabel));
      expect(find.byType(ShareSheet), findsNothing);
      expect(
        find.text('Bryan challenged you: Intro to Computing Quiz'),
        findsOneWidget,
      );
    });

    testWidgets('no share action on a quiz without share settings', (
      tester,
    ) async {
      await pumpFriends(
        tester,
        open: Routes.quizSetup(sampleQuizId),
        realSetup: true,
        sharing: ScriptedSharing(failSettings: true),
      );
      expect(find.byType(QuizSetupScreen), findsOneWidget);
      expect(find.byKey(QuizSetupScreen.shareKey), findsNothing);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await _openSheet(tester, size: const Size(360, 800), textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(find.text(ShareSheet.titleOf(SharedKind.quiz)), findsOneWidget);
    });

    test('the message and the caption', () {
      expect(
        shareCaptionOf(sampleShareSettings),
        'ITE13 · 20 items · by Bryan',
      );
      expect(
        shareMessageOf(sampleShareSettings.copyWith(challengeMode: false)),
        'Try my quiz "Intro to Computing Quiz" on ClassMeet. '
        'classmeet.app/q/7HX2',
      );
      expect(shareCodeOf('classmeet.app/q/7HX2'), '7HX2');
    });
  });

  group('CF15 Shared link preview', () {
    final link = Routes.sharedLink(sampleShareCode);

    testWidgets('the challenge, the buttons and the top players', (
      tester,
    ) async {
      await pumpFriends(tester, open: link);
      expect(find.text('classmeet.app/q/7HX2'), findsOneWidget);
      expect(
        find.text('Bryan challenged you: Intro to Computing Quiz'),
        findsOneWidget,
      );
      expect(find.text('20 questions · score to beat: 17/20'), findsOneWidget);
      expect(find.text(SharedLinkScreen.playLabel), findsOneWidget);
      expect(find.text(SharedLinkScreen.getAppLabel), findsOneWidget);
      expect(find.text(SharedLinkScreen.playersTitle), findsOneWidget);
      for (final text in [
        '#1',
        'Ara Dela Cruz',
        '4:12',
        '19/20',
        '#3',
        'Owl_2209',
        '6:05',
      ]) {
        // Within the ranking: the comments below name people too (D-43).
        expect(
          find.descendant(
            of: find.byType(LinkPlayerRow),
            matching: find.text(text),
          ),
          findsOneWidget,
        );
      }
      // The foot comes after the comments.
      await tester.scrollUntilVisible(
        find.text(SharedLinkScreen.footer),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(SharedLinkScreen.footer), findsOneWidget);
    });

    testWidgets('Play now opens the quiz; Get the app explains', (
      tester,
    ) async {
      final router = await pumpFriends(tester, open: link);
      await tester.tap(find.text(SharedLinkScreen.getAppLabel));
      await tester.pumpAndSettle();
      expect(find.text(SharedLinkScreen.getAppNote), findsOneWidget);
      await tester.tap(find.text(SharedLinkScreen.playLabel));
      await tester.pumpAndSettle();
      expect(stubOf('setup $sampleQuizId'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(SharedLinkScreen), findsOneWidget);
    });

    testWidgets('no challenge and no ranking: shared, no top players', (
      tester,
    ) async {
      final sharing = ScriptedSharing();
      await sharing.saveShareSettings(
        sampleShareSettings.copyWith(showRanking: false, challengeMode: false),
      );
      await pumpFriends(tester, open: link, sharing: sharing);
      expect(
        find.text('Bryan shared a quiz: Intro to Computing Quiz'),
        findsOneWidget,
      );
      expect(find.text('20 questions'), findsOneWidget);
      expect(find.text(SharedLinkScreen.playersTitle), findsNothing);
    });

    testWidgets('an unknown or private link does not open', (tester) async {
      await pumpFriends(tester, open: Routes.sharedLink('N5S2'));
      expect(find.text(SharedLinkScreen.unknownTitle), findsOneWidget);
      expect(find.text(SharedLinkScreen.unknownMessage), findsOneWidget);
    });

    testWidgets('fits 360 with text ×1.3', (tester) async {
      await pumpFriends(
        tester,
        open: link,
        size: const Size(360, 800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('player times and scores', () {
      expect(
        LinkPlayerRow.timeOf(const Duration(minutes: 6, seconds: 5)),
        '6:05',
      );
      expect(LinkPlayerRow.scoreOf(sampleTopPlayers.first), '19/20');
      expect(
        SharedLinkScreen.lineOf(
          const SharedLinkPreview(
            code: 'X',
            link: 'x',
            owner: PersonBrief(id: 'a', name: 'Ara', handle: '@ara'),
            itemId: 'q',
            title: 'T',
            itemCount: 1,
          ),
        ),
        '1 question',
      );
    });
  });
}
