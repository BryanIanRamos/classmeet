import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/profile/presentation/screens/mascot_editor_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// The owl mascot (D-44): "My owl" with the real Rive owl. Needs Rive's
/// library for the host (`dart run rive_native:setup --platform windows`);
/// run with `--enable-impeller`.
void main() {
  late rive.File file;
  setUpAll(() async {
    await rive.RiveNative.init();
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  testWidgets('my owl', (tester) async {
    await renderScreen(
      tester,
      'owl/01_my_owl',
      const MascotEditorScreen(),
      fullPage: true,
      settle: false,
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightArtProvider.overrideWith((_) => file),
      ],
      prepare: (tester) async {
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      },
    );
  });

  testWidgets('my owl: a hat', (tester) async {
    await renderScreen(
      tester,
      'owl/02_my_owl_hat',
      const MascotEditorScreen(),
      settle: false,
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightArtProvider.overrideWith((_) => file),
      ],
      prepare: (tester) async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.tap(find.text('Hat'));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.tap(find.text('Wizard hat · 500 study points'));
        await tester.tap(find.text('Beanie'));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      },
    );
  });

  for (final (name, page) in [
    ('owl/03_profile', const ProfileScreen()),
    ('owl/04_person_ara', const PersonProfileScreen(personId: 'ara-dela-cruz')),
    ('owl/05_person_eya', const PersonProfileScreen(personId: 'eya-santos')),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        settle: false,
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          bossFightArtProvider.overrideWith((_) => file),
        ],
        prepare: (tester) async {
          for (var i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
        },
      );
    });
  }
}
