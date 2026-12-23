import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/selection/selectable_card.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/privacy_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/privacy_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Settings → Privacy and data (GAP-74).

class _Profiles extends FakeProfileRepository {
  _Profiles() : super(FakeConfig.instant);

  bool failVisibility = false;
  bool failDelete = false;

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() async =>
      OnboardingPrefs(consentedAt: DateTime(2026, 12, 3, 9));

  @override
  Future<void> saveRankingVisibility(RankingVisibility visibility) async {
    if (failVisibility) throw const RepositoryException('stub');
    return super.saveRankingVisibility(visibility);
  }

  @override
  Future<void> deleteAccount() async {
    if (failDelete) throw const RepositoryException('stub');
    return super.deleteAccount();
  }
}

Future<void> _open(
  WidgetTester tester,
  _Profiles profiles, {
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    size: size,
    location: Routes.settingsPage('privacy'),
    overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _chosen(WidgetTester tester, RankingVisibility v) => tester
    .widget<SelectableCard>(
      find.byKey(PrivacySettingsScreen.visibilityKeyOf(v)),
    )
    .selected;

void main() {
  test('the consent line reads well', () {
    expect(
      PrivacySettingsScreen.consentOf(DateTime(2026, 12, 3)),
      'You agreed to the Terms of Use and to ClassMeet processing your '
      'study data on Dec 3, 2026.',
    );
    expect(
      PrivacySettingsScreen.consentOf(null),
      endsWith('when you signed up.'),
    );
  });

  testWidgets('rankings, consent and data', (tester) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    expect(find.text(PrivacySettingsScreen.title), findsOneWidget);
    expect(_chosen(tester, sampleRankingVisibility), isTrue);
    expect(find.text(sampleUser.username), findsOneWidget);
    expect(
      find.text(PrivacySettingsScreen.consentOf(DateTime(2026, 12, 3))),
      findsOneWidget,
    );

    await _tap(
      tester,
      find.byKey(
        PrivacySettingsScreen.visibilityKeyOf(RankingVisibility.anonymous),
      ),
    );
    expect(_chosen(tester, RankingVisibility.anonymous), isTrue);
    expect(
      await profiles.fetchRankingVisibility(),
      RankingVisibility.anonymous,
    );
  });

  testWidgets('a failed ranking save puts the old choice back', (tester) async {
    final profiles = _Profiles()..failVisibility = true;
    await _open(tester, profiles);
    await _tap(
      tester,
      find.byKey(
        PrivacySettingsScreen.visibilityKeyOf(RankingVisibility.anonymous),
      ),
    );
    expect(_chosen(tester, sampleRankingVisibility), isTrue);
    expect(find.text(PrivacyController.saveFailed), findsOneWidget);
  });

  testWidgets('Download a copy asks once and says where it goes', (
    tester,
  ) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    await _tap(tester, find.byKey(PrivacySettingsScreen.copyKey));
    expect(profiles.dataCopies, 1);
    expect(
      find.text(PrivacySettingsScreen.copySentOf(sampleUser.email)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<AppButton>(find.byKey(PrivacySettingsScreen.copyKey))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Delete needs DELETE typed, then signs out', (tester) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    await _tap(tester, find.byKey(PrivacySettingsScreen.deleteKey));
    expect(find.text(DeleteAccountSheet.title), findsOneWidget);
    AppButton confirm() =>
        tester.widget<AppButton>(find.byKey(DeleteAccountSheet.confirmKey));
    expect(confirm().onPressed, isNull);
    await tester.enterText(
      find.descendant(
        of: find.byKey(DeleteAccountSheet.fieldKey),
        matching: find.byType(EditableText),
      ),
      'DELETE',
    );
    await tester.pump();
    expect(confirm().onPressed, isNotNull);
    await _tap(tester, find.byKey(DeleteAccountSheet.confirmKey));
    expect(profiles.deleted, isTrue);
    expect(find.byType(PrivacySettingsScreen), findsNothing);
  });

  testWidgets('closing the sheet deletes nothing', (tester) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    await _tap(tester, find.byKey(PrivacySettingsScreen.deleteKey));
    await _tap(tester, find.bySemanticsLabel('Close'));
    expect(profiles.deleted, isFalse);
    expect(find.byType(PrivacySettingsScreen), findsOneWidget);
  });

  testWidgets('a failed delete stays and says so', (tester) async {
    final profiles = _Profiles()..failDelete = true;
    await _open(tester, profiles);
    await _tap(tester, find.byKey(PrivacySettingsScreen.deleteKey));
    await tester.enterText(
      find.descendant(
        of: find.byKey(DeleteAccountSheet.fieldKey),
        matching: find.byType(EditableText),
      ),
      'DELETE',
    );
    await tester.pump();
    await _tap(tester, find.byKey(DeleteAccountSheet.confirmKey));
    expect(find.byType(PrivacySettingsScreen), findsOneWidget);
    expect(find.text(PrivacyController.deleteFailed), findsOneWidget);
  });

  testWidgets('fits 360 with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(tester, _Profiles(), size: const Size(360, 640));
    await tester.scrollUntilVisible(
      find.byKey(PrivacySettingsScreen.deleteKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
