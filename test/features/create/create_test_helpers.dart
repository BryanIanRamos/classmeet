/// Shared helpers for the Create sheet (119) and Create screen (121) tests:
/// open the signed-in app on Home with fake data, open the overlay or the
/// screen, and find the rows.
library;

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/presentation/screens/create_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/create_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

export '../home/home_test_helpers.dart'
    show container, emptyConfig, errorConfig, evening, location, router;

/// The smallest phone the app supports and the design's phone.
const createSizes = [Size(360, 640), Size(428, 926)];

/// The system font size the layouts are also checked at.
const largeText = 1.3;

/// The status bar of a typical phone, in dp.
const statusBar = 48.0;

/// The finder of the row of [tool] (in the sheet or on the screen).
Finder toolRow(CreateTool tool) =>
    find.byKey(ValueKey('create-tool-${tool.name}'));

/// The "x" the bottom nav shows while Create is open.
final navClose = find.byKey(const ValueKey('nav-create-close'));

/// The "+" the bottom nav shows while Create is closed.
final navOpen = find.byKey(const ValueKey('nav-create-open'));

/// Sets the system text scale for the rest of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Gives the view a status bar of [height] dp for the rest of the test.
void setStatusBar(WidgetTester tester, double height) {
  final padding = FakeViewPadding(top: height * tester.view.devicePixelRatio);
  tester.view
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Sizes the view to [size] dp for the rest of the test: for layout and for
/// `MediaQuery`. `setSurfaceSize` alone resizes the layout but leaves the
/// `MediaQuery` size at the default 800 x 600, which the sheet reads.
void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// Opens the signed-in app on Home at [size] and then the Create overlay with
/// the bottom nav's "+". [tab] moves to another tab root first: the Home and
/// Study greeting header overflows by 4 dp at text size 1.3 (AppNavbarTop), so
/// the large-text checks of the sheet run over a tab without it.
Future<void> pumpCreateSheet(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  String tab = Routes.home,
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  await pumpHome(tester, config: config, size: size, overrides: overrides);
  if (tab != Routes.home) {
    router(tester).go(tab);
    await tester.pumpAndSettle();
  }
  await tester.tap(navOpen);
  await tester.pumpAndSettle();
}

/// Opens the signed-in app on Home at [size] and pushes the Create screen on
/// it (Back has somewhere to go). With [underneath] false the screen is the
/// only page, as after a deep link.
Future<void> pumpCreateScreen(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  bool underneath = true,
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: underneath ? Routes.create : Routes.home,
    overrides: overrides,
  );
  if (!underneath) {
    router(tester).go(Routes.create);
    await tester.pumpAndSettle();
  }
}

/// The Create screen on its own, without the router: to look at its loading,
/// empty and error states while nothing else in the app reads the same data.
/// Pass `settle: false` to stop after a few frames (a pending load).
Future<void> pumpCreateAlone(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(config), ...overrides],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: const CreateScreen()),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The Create sheet on its own, pinned to the bottom of the screen as the
/// overlay places it, without the shell or the router: to look at the badge
/// while the wallet loads, a state the app's other screens cannot share.
Future<void> pumpSheetAlone(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(config), ...overrides],
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: CreateSheet(onClose: () {}),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A draft for the tests.
Draft draft(
  String id, {
  String title = 'A draft',
  CreateTool tool = CreateTool.manualQuiz,
}) => Draft(
  id: id,
  title: title,
  tool: tool,
  updatedAt: DateTime(2026, 11, 22, 18),
);
