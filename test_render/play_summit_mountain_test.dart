import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_preview_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// The Summit Climb's live mountain (D-49) through its debug preview: the
/// team climbing, a slip and its swing, a camp, the summit, as moments in
/// `design/renders/summit-climb-preview/`. Needs Rive's host library.
///
/// ```
/// flutter test --enable-impeller test_render/play_summit_mountain_test.dart
/// ```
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

  List<Override> riveArt() => [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    bossFightArtProvider.overrideWith((_) => file),
  ];

  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
  }

  Future<void> shot(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester) play,
  ) => renderScreen(
    tester,
    'summit-climb-preview/$name',
    const SummitClimbPreviewScreen(),
    overrides: riveArt(),
    settle: false,
    prepare: (t) async {
      await run(t, 400);
      await play(t);
    },
  );

  testWidgets('start', (t) => shot(t, '01_start', (_) async {}));
  testWidgets('climbing', (t) {
    return shot(t, '02_climbing', (t) async {
      await tap(t, 'Right answer');
      await run(t, 500);
    });
  });
  testWidgets('slip falling', (t) {
    return shot(t, '03_slip_swing', (t) async {
      await tap(t, 'Jun slips');
      await run(t, 350);
    });
  });
  testWidgets('slip other side', (t) {
    return shot(t, '04_slip_back', (t) async {
      await tap(t, 'Jun slips');
      await run(t, 1300);
    });
  });
  testWidgets('pulled up', (t) {
    return shot(t, '05_pulled_up', (t) async {
      await tap(t, 'Jun slips');
      await run(t, 1500);
      await tap(t, 'Pull Jun up');
      await run(t, 1200);
    });
  });
  testWidgets('camp and storm', (t) {
    return shot(t, '06_camp_storm', (t) async {
      await tap(t, 'Reach camp');
      await run(t, 5000);
      await tap(t, 'Storm closer');
      await tap(t, 'Storm closer');
      await run(t, 3000);
    });
  });
  testWidgets('summit', (t) {
    return shot(t, '07_summit', (t) async {
      await tap(t, 'Summit');
      await run(t, 15000);
    });
  });
}
