import 'dart:io' as io;
import 'dart:math';

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/profile/presentation/screens/mascot_editor_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// The owl mascot (D-44): "My owl" with the real Rive owl. Needs Rive's
/// library for the host (`dart run rive_native:setup --platform windows`);
/// run with `--enable-impeller`.
void main() {
  late rive.File file;
  setUpAll(() async {
    expect(
      await rive.RiveNative.init(),
      isNot(isA<rive.RiveNativeInitFailed>()),
    );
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

  testWidgets('owl/06_rush_tokens', (tester) async {
    const rush = RushSetup(quizId: 'intro-computing');
    await renderScreen(
      tester,
      'owl/06_rush_tokens',
      const SemesterRushScreen(setup: rush),
      settle: false,
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightArtProvider.overrideWith((_) => file),
        semesterRushRandomProvider.overrideWith((_) => Random(3)),
        semesterRushClockProvider.overrideWithValue(false),
      ],
      prepare: (tester) async {
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SemesterRushScreen)),
        );
        final provider = semesterRushControllerProvider(rush);
        // Plays along until the user's turn, where all four owls stand.
        for (var i = 0; i < 200; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final s = container.read(provider).value;
          if (s == null) continue;
          if (s.phase == RushPhase.choosing) break;
          final c = container.read(provider.notifier);
          switch (s.phase) {
            case RushPhase.answering:
              final round = s.ask!.round;
              if (round.isTyped) {
                c.type(round.answer);
                c.submit();
              } else {
                c.answer(round.correctIndex);
              }
            case RushPhase.waiting:
              c.tick();
            case _:
              c.next();
          }
        }
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      },
    );
  });
}
