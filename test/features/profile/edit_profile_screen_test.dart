import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/device/note_picker.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/catalog_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/models/profile.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/edit_profile_controller.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:classmeet/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:classmeet/features/profile/presentation/widgets/profile_photo.dart';
import 'package:classmeet/features/profile/presentation/widgets/profile_photo_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Edit profile (GAP-72): the picture, username, school, program and year.

/// Profile repository whose saves fail while [failing] is set.
class _FlakyProfiles extends FakeProfileRepository {
  _FlakyProfiles() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    if (failing) throw const RepositoryException('stub failure');
    return super.saveProfile(profile);
  }
}

/// A picker whose photo cannot be opened.
class _BrokenPicker implements NotePicker {
  static const _failure = RepositoryException('no camera or gallery');

  @override
  Future<PickedNote?> takePhoto() async => throw _failure;

  @override
  Future<PickedNote?> choosePhoto() async => throw _failure;

  @override
  Future<PickedNote?> chooseFile() async => throw _failure;
}

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.editProfile,
    overrides: overrides,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _username = find.descendant(
  of: find.byKey(EditProfileScreen.usernameKey),
  matching: find.byType(EditableText),
);
final _program = find.descendant(
  of: find.byKey(EditProfileScreen.programKey),
  matching: find.byType(EditableText),
);
final _save = find.byKey(EditProfileScreen.saveKey);

bool _canSave(WidgetTester tester) =>
    tester.widget<AppButton>(_save).onPressed != null;

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

String? _photo(WidgetTester tester) =>
    tester.widget<ProfilePhoto>(find.byType(ProfilePhoto)).path;

void main() {
  testWidgets('shows the stored profile, with Save off', (tester) async {
    await _open(tester);
    expect(find.text(EditProfileScreen.title), findsOneWidget);
    expect(_photo(tester), sampleUser.avatarAsset);
    expect(find.text('Bryan'), findsWidgets);
    expect(find.text(sampleUser.email), findsOneWidget);
    expect(find.text(EditProfileScreen.emailHelper), findsOneWidget);
    expect(find.text('Caraga State University'), findsOneWidget);
    expect(find.text('BSIT 2A'), findsOneWidget);
    final second = tester.widget<AppChip>(
      find.byKey(EditProfileScreen.yearKeyOf(YearLevel.second)),
    );
    expect(second.selected, isTrue);
    expect(_canSave(tester), isFalse);
  });

  testWidgets('a saved edit goes back and the greeting shows it', (
    tester,
  ) async {
    await _open(tester);
    await tester.enterText(_username, 'Bry');
    await tester.enterText(_program, 'BSCS 3B');
    await _tap(
      tester,
      find.byKey(EditProfileScreen.yearKeyOf(YearLevel.third)),
    );
    expect(_canSave(tester), isTrue);

    await _tap(tester, _save);
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(location(tester), Routes.home);
    expect(find.text('Good evening, Bry!'), findsOneWidget);
    final user = await _container(tester).read(profileProvider.future);
    expect(user.programLabel, 'BSCS 3B');
    expect(user.yearLevel, YearLevel.third);
  });

  testWidgets('a short username or empty program says so and stays', (
    tester,
  ) async {
    await _open(tester);
    await tester.enterText(_username, 'Br');
    await tester.enterText(_program, '  ');
    await tester.pump();
    // No error until a save is tried.
    expect(find.text(EditProfileState.usernameShort), findsNothing);

    await _tap(tester, _save);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(EditProfileState.usernameShort), findsOneWidget);
    expect(find.text(EditProfileState.programEmpty), findsOneWidget);
    final user = await _container(tester).read(profileProvider.future);
    expect(user.username, 'Bryan');
  });

  testWidgets('Change photo: a gallery photo, then removing it', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, find.byKey(EditProfileScreen.photoKey));
    expect(find.text(ProfilePhotoSheet.title), findsOneWidget);
    await _tap(tester, find.text(ProfilePhotoAction.gallery.label));
    expect(_photo(tester), SampleNotePicker.samplePhotoPath);
    expect(_canSave(tester), isTrue);

    await _tap(tester, find.byKey(EditProfileScreen.photoKey));
    await _tap(tester, find.text(ProfilePhotoAction.remove.label));
    expect(_photo(tester), isNull);

    // Without a photo there is nothing to remove.
    await _tap(tester, find.byKey(EditProfileScreen.photoKey));
    expect(find.text(ProfilePhotoAction.remove.label), findsNothing);
  });

  testWidgets('a photo that cannot be opened says so', (tester) async {
    await _open(
      tester,
      overrides: [notePickerProvider.overrideWith((_) => _BrokenPicker())],
    );
    await _tap(tester, find.byKey(EditProfileScreen.photoKey));
    await _tap(tester, find.text(ProfilePhotoAction.gallery.label));
    expect(find.text(EditProfileScreen.photoFailed), findsOneWidget);
    expect(_photo(tester), sampleUser.avatarAsset);
  });

  testWidgets('a failed save keeps the draft and shows an alert', (
    tester,
  ) async {
    final profiles = _FlakyProfiles();
    await _open(
      tester,
      overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
    );
    await tester.enterText(_username, 'Bry');
    await _tap(tester, _save);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text(EditProfileController.saveFailed), findsOneWidget);
    expect(
      find.widgetWithText(AppAlert, EditProfileController.saveFailed),
      findsOneWidget,
    );

    profiles.failing = false;
    await _tap(tester, _save);
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.text('Good evening, Bry!'), findsOneWidget);
  });

  testWidgets('a failed load shows the error state', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
  });

  test('picking a school stores its short name', () async {
    final container = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(editProfileProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(editProfileProvider.future);
    final fsuu = sampleSchools.firstWhere((s) => s.id == 'fsuu');
    container.read(editProfileProvider.notifier).setSchool(fsuu);
    final state = container.read(editProfileProvider).requireValue;
    expect(state.draft.schoolShort, 'FSUU');
    expect(state.school?.id, 'fsuu');
    expect(state.changed, isTrue);
  });

  for (final size in const [Size(360, 640), Size(428, 926)]) {
    testWidgets('no overflow at ${size.width}, text 1.3', (tester) async {
      setTextScale(tester, 1.3);
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(EditProfileScreen.yearKeyOf(YearLevel.fifthPlus)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
