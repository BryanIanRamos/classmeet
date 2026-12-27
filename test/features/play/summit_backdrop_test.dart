import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_preview_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

/// The Summit Climb mountain from the Rive file (D-49). The tests that play
/// the real file need Rive's library for the host; without it they are
/// skipped: `dart run rive_native:setup --platform windows` (or `linux`).

const _noLibrary = 'no Rive library: dart run rive_native:setup';

rive.File? _file;

Future<void> _pump(
  WidgetTester tester, {
  rive.File? file,
  bool reduceMotion = false,
}) async {
  tester.view
    ..physicalSize = const Size(428, 870)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [bossFightArtProvider.overrideWith((_) async => file)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: const SummitClimbPreviewScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    try {
      if (!await rive.RiveNative.init()) return;
    } catch (_) {
      return;
    }
    _file = await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    );
  });

  /// A test that needs the real file.
  void testArt(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        if (_file == null) return markTestSkipped(_noLibrary);
        await body(tester);
      });

  testArt('the file has the mountain, drawn for the route, with its loop', (
    tester,
  ) async {
    final artboard = _file!.artboard(SummitBackdropArt.artboard);
    expect(artboard, isNotNull);
    expect(artboard!.width, SummitBackdropArt.width);
    expect(artboard.height, SummitBackdropArt.height);
    final machine = artboard.defaultStateMachine();
    expect(machine, isNotNull);
    machine!.dispose();
    artboard.dispose();
  });

  testArt('the climb draws its mountain from the file, and it moves', (
    tester,
  ) async {
    await _pump(tester, file: _file);
    final art = tester.widget<SummitBackdropArt>(
      find.byType(SummitBackdropArt),
    );
    expect(art.animate, isTrue);
    expect(
      find.descendant(
        of: find.byType(SummitBackdropArt),
        matching: find.byType(rive.RiveWidget),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testArt('with reduced motion the mountain stands still', (tester) async {
    await _pump(tester, file: _file, reduceMotion: true);
    final art = tester.widget<SummitBackdropArt>(
      find.byType(SummitBackdropArt),
    );
    expect(art.animate, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without the file the painted mountain stays', (tester) async {
    await _pump(tester);
    expect(find.byType(SummitBackdropArt), findsNothing);
  });
}
