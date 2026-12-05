import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_avatar.dart';
import 'package:classmeet/core/widgets/display/app_list_row.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/profile.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Provisional (GAP-07) profile page: the user, four placeholder rows and a
/// log-out button, with an error state that can be retried.

const _notice = "Profile isn't designed yet. These rows are placeholders.";
const _detail = 'Owl_4821 · BSIT 2A · CSU';
const _rows = {
  'Talon credits': Routes.talonCredits,
  'My classes': Routes.studyClasses,
  'Downloads': Routes.downloads,
  'Settings': Routes.settings,
};

final _back = find.bySemanticsLabel('Back');
final _logOut = find.widgetWithText(AppButton, 'Log out');
final _retry = find.text('Try again');

/// Profile repository that fails every call while [failing] is set.
class _FlakyProfiles extends FakeProfileRepository {
  _FlakyProfiles() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<UserProfile> fetchProfile() async {
    if (failing) throw const RepositoryException('stub failure');
    return super.fetchProfile();
  }
}

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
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

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Pumps [screen] alone (no Home underneath it), so a layout check sees only
/// this page. Home already overflows at text 1.3 on 428x926 (a separate
/// issue), which would otherwise fail these tests.
Future<void> _pumpAlone(
  WidgetTester tester,
  Widget screen, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('ProfileScreen (GAP-07): the placeholder page', () {
    testWidgets('shows the notice, the user and the four rows', (tester) async {
      await _open(tester);

      expect(find.text(ProfileScreen.title), findsOneWidget);
      expect(find.widgetWithText(AppAlert, _notice), findsOneWidget);
      expect(find.byType(AppAvatar), findsOneWidget);
      expect(find.text(sampleUser.username), findsOneWidget);
      expect(find.text(_detail), findsOneWidget);
      for (final label in _rows.keys) {
        expect(find.widgetWithText(AppListRow, label), findsOneWidget);
      }
      expect(find.widgetWithText(AppButton, 'Log out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the detail line skips empty parts', (tester) async {
      expect(ProfileScreen.detailLine(sampleUser), 'Owl_4821 · BSIT 2A · CSU');
      expect(
        ProfileScreen.detailLine(
          sampleUser.copyWith(nickname: '', schoolShort: ''),
        ),
        'BSIT 2A',
      );
    });

    for (final entry in _rows.entries) {
      testWidgets('${entry.key} opens its route', (tester) async {
        await _open(tester);
        await _reveal(tester, find.widgetWithText(AppListRow, entry.key));
        await tester.tap(find.widgetWithText(AppListRow, entry.key));
        await tester.pumpAndSettle();
        expect(location(tester), entry.value);
        // Unmount the opened page so the next test starts from a clean tree.
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the back button pops to Home', (tester) async {
      await _open(tester);
      expect(location(tester), Routes.profile);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('log out signs out and lands on the splash', (tester) async {
      await _open(tester);
      await _reveal(tester, _logOut);
      await tester.tap(_logOut);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.splash);
    });
  });

  group('ProfileScreen (GAP-07): failures', () {
    testWidgets('an error shows the error state with a retry', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(sampleUser.username), findsNothing);
      expect(_retry, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Try again loads the profile once the repository recovers', (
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
      expect(find.text(sampleUser.username), findsOneWidget);
    });
  });

  group('ProfileScreen (GAP-07): layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            await _pumpAlone(
              tester,
              const ProfileScreen(),
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(AppAlert), findsOneWidget);
            await _reveal(tester, _logOut);
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(_logOut).bottom,
              lessThanOrEqualTo(size.height),
            );
          },
        );
      }
    }
  });
}
