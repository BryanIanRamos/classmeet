import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/friends_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/profile.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/friends/presentation/screens/follow_list_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_button.dart';
import 'package:classmeet/features/friends/presentation/widgets/follow_counts_line.dart';
import 'package:classmeet/features/planner/presentation/widgets/plan_row.dart';
import 'package:classmeet/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/mascot_editor_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:classmeet/features/profile/presentation/widgets/mascot_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Profile (PP1): the student, their numbers, who their reviewers helped,
/// badges, and the rows to their quizzes and wallet.

const _detail = '@bryan · BSIT 2A · CSU';
const _helped = 'Your reviewers helped 86 classmates';
const _top = 'Number Systems Reviewer · 41 students · 12 said it helped';
const _helpful = 'Your comments were marked helpful 58 times';

final _back = find.bySemanticsLabel('Back');
final _gear = find.bySemanticsLabel(ProfileScreen.settingsLabel);
final _retry = find.text('Try again');
final _walletRow = find.widgetWithText(PlanRow, ProfileScreen.walletRowTitle);

/// The [Semantics] widget that labels a tile or a badge.
Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

/// Profile repository whose summary fails while [failing] is set.
class _FlakyProfiles extends FakeProfileRepository {
  _FlakyProfiles() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<ProfileSummary> fetchProfileSummary() async {
    if (failing) throw const RepositoryException('stub failure');
    return super.fetchProfileSummary();
  }
}

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  // A fresh scope each time: the navigator key is shared by every test.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.profile,
    overrides: overrides,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pumps [ProfileScreen] alone, so a layout check sees only this page.
Future<void> _pumpAlone(
  WidgetTester tester, {
  required Size size,
  required double textScale,
  FakeConfig config = FakeConfig.instant,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      ],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: const ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('ProfileScreen (PP1): content', () {
    testWidgets('shows the student, the tiles and the helped card', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text(ProfileScreen.title), findsOneWidget);
      expect(find.text(sampleUser.username), findsOneWidget);
      expect(find.text(_detail), findsOneWidget);
      final friends = sampleFriends.length;
      expect(_label('$friends Friends'), findsOneWidget);
      expect(_label('14 Reviewers'), findsOneWidget);
      expect(_label('21 days Best streak'), findsOneWidget);
      expect(find.text(ProfileScreen.editLabel), findsOneWidget);
      expect(find.text(ProfileScreen.shareLabel), findsOneWidget);
      expect(find.text(_helped), findsOneWidget);
      expect(find.text(_top), findsOneWidget);
      expect(find.text(_helpful), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows four badges, the unearned one marked, and the rows', (
      tester,
    ) async {
      await _open(tester);
      await tester.ensureVisible(_walletRow);
      await tester.pumpAndSettle();

      expect(find.text(ProfileScreen.badgesTitle), findsOneWidget);
      expect(find.text(ProfileScreen.viewAllLabel), findsOneWidget);
      for (final badge in sampleProfileSummary.badges) {
        expect(find.text(badge.title), findsOneWidget);
      }
      expect(_label('Comeback, +20 on a retake'), findsOneWidget);
      expect(_label('Mistake fixer, 50 fixed, not earned yet'), findsOneWidget);
      expect(find.text(ProfileScreen.badgesNote), findsOneWidget);
      expect(find.text('14 shared · 3 private'), findsOneWidget);
      expect(find.text('300 points · 24 Talons'), findsOneWidget);
    });

    test('the lines read well', () {
      expect(ProfileScreen.detailLineOf('@bryan', sampleUser), _detail);
      expect(
        ProfileScreen.detailLineOf('', sampleUser.copyWith(schoolShort: '')),
        'BSIT 2A',
      );
      expect(ProfileScreen.streakOf(1), '1 day');
      expect(ProfileScreen.helpedOf(1), 'Your reviewers helped 1 classmate');
      expect(
        ProfileScreen.helpfulOf(1),
        'Your comments were marked helpful 1 time',
      );
      expect(ProfileScreen.walletLineOf(1, 1), '1 point · 1 Talon');
      expect(
        ProfileScreen.shareTextOf('@bryan'),
        'Add me on ClassMeet: @bryan',
      );
    });
  });

  group('ProfileScreen (PP1): actions', () {
    testWidgets('"See your public profile" opens it (D-43)', (tester) async {
      await _open(tester);
      await _tap(tester, find.text(ProfileScreen.publicRowTitle));
      expect(location(tester), Routes.person(sampleUser.id));
      expect(find.text(PersonProfileScreen.selfNote), findsOneWidget);
      // The student's shares beyond Private show as others see them.
      expect(find.text('Intro to Computing Quiz'), findsOneWidget);
      expect(find.text('Data Structure Reviewer'), findsOneWidget);
    });

    testWidgets('the follow counts open the student\'s lists (D-35)', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('5 followers'), findsOneWidget);
      expect(find.text('3 following'), findsOneWidget);
      await _tap(tester, find.byKey(FollowCountsLine.followersKey));
      expect(location(tester), Routes.personFollowers(sampleUser.id));
      expect(find.byType(FollowListScreen), findsOneWidget);
      expect(find.text('Mika Ramos'), findsOneWidget);
      // Follow back someone who follows the student.
      await _tap(tester, find.byKey(FollowButton.keyOf('mika-ramos')));
      await _tap(tester, _back);
      expect(find.text('4 following'), findsOneWidget);
    });

    testWidgets('the owl card: motto and vibes; Customize opens My owl', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(ProfileScreen.owlTitle), findsOneWidget);
      expect(
        find.text(MascotCard.mottoOf('Small steps, every day.')),
        findsOneWidget,
      );
      expect(find.text('Quiz grinder'), findsOneWidget);
      await _tap(tester, find.text(MascotCard.customizeLabel));
      expect(location(tester), Routes.mascot);
      expect(find.byType(MascotEditorScreen), findsOneWidget);
    });

    testWidgets('the gear opens Settings', (tester) async {
      await _open(tester);
      await _tap(tester, _gear);
      expect(location(tester), Routes.settings);
    });

    testWidgets('Edit profile opens Edit profile', (tester) async {
      await _open(tester);
      await _tap(tester, find.text(ProfileScreen.editLabel));
      expect(location(tester), Routes.editProfile);
      expect(find.byType(EditProfileScreen), findsOneWidget);
    });

    testWidgets('Share profile copies the invite and says so', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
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
      await _open(tester);
      expect(find.text(ProfileScreen.sharedNote), findsNothing);

      await _tap(tester, find.text(ProfileScreen.shareLabel));

      expect(copied, 'Add me on ClassMeet: @bryan');
      expect(find.text(ProfileScreen.sharedNote), findsOneWidget);
    });

    testWidgets('View all opens the badges placeholder (GAP-73)', (
      tester,
    ) async {
      await _open(tester);
      await _tap(tester, find.text(ProfileScreen.viewAllLabel));
      expect(location(tester), Routes.badges);
      expect(find.byType(ComingSoonScreen), findsOneWidget);
    });

    testWidgets('My reviewers and quizzes opens Your quizzes', (tester) async {
      await _open(tester);
      await _tap(
        tester,
        find.widgetWithText(PlanRow, ProfileScreen.reviewersRowTitle),
      );
      expect(location(tester), Routes.studyQuizzes);
    });

    testWidgets('Wallet and credits opens the wallet', (tester) async {
      await _open(tester);
      await _tap(tester, _walletRow);
      expect(location(tester), Routes.wallet);
    });

    testWidgets('the back button pops to Home', (tester) async {
      await _open(tester);
      await _tap(tester, _back);
      expect(location(tester), Routes.home);
    });
  });

  group('ProfileScreen (PP1): scenarios', () {
    testWidgets('empty: zero tiles, an invitation and no badges', (
      tester,
    ) async {
      await _open(tester, config: emptyConfig);

      expect(_label('0 Friends'), findsOneWidget);
      expect(_label('0 days Best streak'), findsOneWidget);
      expect(find.text(ProfileScreen.noHelpTitle), findsOneWidget);
      expect(find.text(ProfileScreen.noHelpLine), findsOneWidget);
      expect(find.text(_helpful), findsNothing);
      await tester.ensureVisible(_walletRow);
      await tester.pumpAndSettle();
      expect(find.text(ProfileScreen.noBadges), findsOneWidget);
      expect(find.text(ProfileScreen.viewAllLabel), findsNothing);
      expect(find.text(ProfileScreen.badgesNote), findsNothing);
      expect(find.text('0 shared · 0 private'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error: the error state with a retry', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(sampleUser.username), findsNothing);
      expect(_retry, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Try again loads the page once the repository recovers', (
      tester,
    ) async {
      final profiles = _FlakyProfiles();
      await _open(
        tester,
        overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
      );
      expect(find.byType(ErrorState), findsOneWidget);

      profiles.failing = false;
      await tester.tap(_retry);
      await tester.pumpAndSettle();

      expect(find.byType(ErrorState), findsNothing);
      expect(find.text(_helped), findsOneWidget);
    });
  });

  group('ProfileScreen (PP1): layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            await _pumpAlone(tester, size: size, textScale: scale);
            expect(tester.takeException(), isNull);
            await tester.scrollUntilVisible(
              _walletRow,
              120,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(_walletRow).bottom,
              lessThanOrEqualTo(size.height),
            );
          },
        );
      }
    }
  });
}
