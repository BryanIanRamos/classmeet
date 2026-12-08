import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/device/code_scanner.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/application/scan_class_controller.dart';
import 'package:classmeet/features/home/presentation/screens/join_class_preview_screen.dart';
import 'package:classmeet/features/home/presentation/screens/scan_class_screen.dart';
import 'package:classmeet/features/home/presentation/widgets/scan_viewfinder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'home_test_helpers.dart';
import 'join_test_helpers.dart';

const _previewKey = ValueKey('camera preview');

final _preview = find.byKey(_previewKey, skipOffstage: false);

/// A camera that reads whatever the test says it saw.
class _Camera implements CodeScanner {
  ValueChanged<String>? _onCode;
  VoidCallback? _onUnavailable;

  @override
  bool get hasCamera => true;

  @override
  Widget preview({
    required ValueChanged<String> onCode,
    required VoidCallback onUnavailable,
  }) {
    _onCode = onCode;
    _onUnavailable = onUnavailable;
    return const SizedBox.expand(key: _previewKey);
  }

  void read(String text) => _onCode!(text);

  void fail() => _onUnavailable!();
}

/// Opens Scan class QR over Join a class with [camera].
Future<void> _scan(
  WidgetTester tester,
  _Camera camera, {
  List<Override> overrides = const [],
  Size size = const Size(428, 926),
}) async {
  await pumpHome(
    tester,
    location: Routes.joinClass,
    overrides: [codeScannerProvider.overrideWithValue(camera), ...overrides],
    size: size,
  );
  router(tester).push(Routes.joinClassScan).ignore();
  await tester.pumpAndSettle();
}

Future<void> _read(WidgetTester tester, _Camera camera, String text) async {
  camera.read(text);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(AppIcons.chevronLeft));
  await tester.pumpAndSettle();
}

void main() {
  group('CS1 with a camera', () {
    testWidgets('the camera takes the glyph\'s place in the viewfinder', (
      tester,
    ) async {
      await _scan(tester, _Camera());
      expect(_preview, findsOneWidget);
      expect(find.byType(ScanQrGlyph), findsNothing);
      expect(find.text('VIEWFINDER'), findsOneWidget);
      expect(find.text('Ready to scan'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Camera viewfinder',
        ),
        findsOneWidget,
      );
      // The panel keeps its size; the camera spans it by 144.
      final panel = tester.getRect(find.byType(ScanViewfinder));
      expect(panel.size, const Size(380, 214));
      final camera = tester.getRect(_preview);
      expect(camera.size, const Size(380 - 28, 144));
      expect(camera.top - panel.top, 12);
    });

    testWidgets('fits at 360 with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _scan(tester, _Camera(), size: const Size(360, 640));
      expect(_preview, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a read class code opens its preview; the camera stops under '
        'it and starts again on the way back', (tester) async {
      final camera = _Camera();
      await _scan(tester, camera);
      await _read(tester, camera, sampleClassCode);
      expect(location(tester), Routes.joinClassPreview(sampleClassCode));
      expect(find.byType(JoinClassPreviewScreen), findsOneWidget);
      expect(_preview, findsNothing);

      await _back(tester);
      expect(location(tester), Routes.joinClassScan);
      expect(_preview, findsOneWidget);
    });

    testWidgets('a class link opens its class', (tester) async {
      final camera = _Camera();
      await _scan(tester, camera);
      await _read(tester, camera, 'https://classmeet.app/join/ITE16-2026');
      expect(location(tester), Routes.joinClassPreview('ITE16-2026'));
    });

    testWidgets('the class just closed waits 2 seconds before it opens again', (
      tester,
    ) async {
      final camera = _Camera();
      await _scan(tester, camera);
      await _read(tester, camera, sampleClassCode);
      await _back(tester);

      await _read(tester, camera, sampleClassCode);
      expect(location(tester), Routes.joinClassScan);
      await tester.pump(const Duration(seconds: 2));
      await _read(tester, camera, sampleClassCode);
      expect(location(tester), Routes.joinClassPreview(sampleClassCode));
    });

    testWidgets('reads wait while a code is checked; an unknown one turns the '
        'page into CS2', (tester) async {
      final camera = _Camera();
      final repo = GatedClasses()..lookupGate = Completer<void>();
      await _scan(tester, camera, overrides: [usingClasses(repo)]);
      camera
        ..read('NOPE-0000')
        ..read('NOPE-0000')
        ..read(sampleClassCode);
      await tester.pump();
      expect(find.text(ScanClassScreen.checkingLabel), findsOneWidget);
      expect(repo.lookedUp, ['NOPE-0000']);

      repo.lookupGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Try another class code'), findsOneWidget);
      expect(_preview, findsNothing);

      // Scan again brings the camera back.
      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      expect(_preview, findsOneWidget);
    });

    testWidgets('a camera that cannot start brings the glyph back', (
      tester,
    ) async {
      final camera = _Camera();
      await _scan(tester, camera);
      camera.fail();
      await tester.pump();
      expect(_preview, findsNothing);
      expect(find.byType(ScanQrGlyph), findsOneWidget);
      expect(find.text(ScanClassScreen.cameraOffLabel), findsOneWidget);
      // The sample still opens its class.
      await tester.tap(find.text(ScanClassScreen.sampleLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.joinClassPreview(sampleClassCode));
    });
  });

  test('a code is read from plain text or from a class link', () {
    for (final (text, code) in [
      ('  ITE16-2026 \n', 'ITE16-2026'),
      ('https://classmeet.app/join/ITE16-2026', 'ITE16-2026'),
      ('https://classmeet.app/join/ITE16-2026/', 'ITE16-2026'),
      ('https://classmeet.app/join?code=ITE16-2026', 'ITE16-2026'),
      ('classmeet://join/ITE16-2026', 'ITE16-2026'),
      ('https://classmeet.app', 'https://classmeet.app'),
      ('ITE16:2026', 'ITE16:2026'),
    ]) {
      expect(ScanClassController.codeOf(text), code, reason: text);
    }
  });

  testWidgets('without a camera the viewfinder is drawn', (tester) async {
    await pumpHome(tester, location: Routes.joinClass);
    router(tester).push(Routes.joinClassScan).ignore();
    await tester.pumpAndSettle();
    expect(find.byType(ScanQrGlyph), findsOneWidget);
    expect(find.text('Ready to scan'), findsOneWidget);
  });
}
