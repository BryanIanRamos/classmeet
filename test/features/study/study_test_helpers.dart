/// Shared helpers for the Study feature tests: open the signed-in app on a
/// Study route with fake data and a pinned clock, and read where it is. The
/// scenario configs, the pinned time and the router lookups are the Home
/// tests' (one definition, re-exported).
library;

import 'package:classmeet/app.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart' show evening, router;

export '../home/home_test_helpers.dart'
    show
        container,
        emptyConfig,
        errorConfig,
        evening,
        location,
        reveal,
        richLine,
        router;

/// A viewport tall enough for the whole of My Materials (the design frame is
/// 1329 tall), so nothing needs scrolling.
const tallScreen = Size(428, 1500);

/// Opens the signed-in app on [location] (My Materials by default) at [size],
/// with the fake data of [config] and the clock at [evening].
///
/// [settle] false stops after a couple of frames instead of waiting for every
/// animation to end, to look at a loader.
Future<void> pumpStudy(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = tallScreen,
  String location = Routes.study,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
        clockProvider.overrideWithValue(() => evening),
        ...overrides,
      ],
      retry: (_, _) => null,
      child: const ClassMeetApp(),
    ),
  );
  await tester.pumpAndSettle();
  router(tester).go(location);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}
