/// Shared helpers for the Downloads (90) tests: a download repository whose
/// calls can be held, failed and counted, a harness for the controller, and a
/// router harness with the pages the screen leads to.
library;

import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_download_repository.dart';
import 'package:classmeet/data/models/offline_pack.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/download_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/downloads_controller.dart';
import 'package:classmeet/features/study/presentation/screens/downloads_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

export '../home/home_test_helpers.dart' show emptyConfig, errorConfig;

/// Every answer takes two seconds: a screen shows its loader meanwhile.
const slowConfig = FakeConfig(latency: Duration(seconds: 2));

/// What the stub throws when a call is made to fail.
const stubFailure = RepositoryException('stub failure');

/// The ids of the three sample packs, in the order the fake serves them.
const firstPackId = 'ite13-weeks-1-4';
const secondPackId = 'csc126-midterm';
const thirdPackId = 'ite16-finals';

/// The titles of the sample packs.
const packTitles = [
  'ITE 13 · Weeks 1 to 4',
  'CSC126 · Midterm pack',
  'ITE16 · Finals pack',
];

/// The fake downloads (the sample packs, 120 of 500 MB, both toggles on),
/// whose calls a test can count, hold at a gate and fail.
///
/// Each `before…` hook runs before its call is answered: a hook that waits for
/// a `Completer` holds the call, one that throws fails it (completing a gate
/// with `completeError` does both at once). The call number counts from 1.
/// Without a hook the call goes straight to the fake, which keeps the data: a
/// removed pack stays removed and a saved setting stays saved. A write
/// (`saveSettings`, `removePack`) takes effect once its hook is through; a
/// read answers with the data of the moment it was called, however long its
/// hook holds it, as a slow network would.
class StubDownloads implements DownloadRepository {
  StubDownloads({FakeConfig config = FakeConfig.instant})
    : _fake = FakeDownloadRepository(config);

  final FakeDownloadRepository _fake;

  Future<void> Function(int call)? beforeFetchPacks;
  Future<void> Function(int call)? beforeFetchStorage;
  Future<void> Function(int call)? beforeFetchSettings;
  Future<void> Function(int call, DownloadSettings settings)? beforeSave;
  Future<void> Function(int call, String packId)? beforeRemove;

  int packsCalls = 0;
  int storageCalls = 0;
  int settingsCalls = 0;

  /// What each `saveSettings` call was given, in call order (failed ones too).
  final saves = <DownloadSettings>[];

  /// The pack id of each `removePack` call, in call order.
  final removes = <String>[];

  /// `saveSettings` calls running right now, and the most at the same time.
  int savesInFlight = 0;
  int maxSavesInFlight = 0;

  @override
  Future<List<OfflinePack>> fetchPacks() async {
    final call = ++packsCalls;
    final packs = await _fake.fetchPacks();
    await beforeFetchPacks?.call(call);
    return packs;
  }

  @override
  Future<StorageUsage> fetchStorageUsage() async {
    final call = ++storageCalls;
    final usage = await _fake.fetchStorageUsage();
    await beforeFetchStorage?.call(call);
    return usage;
  }

  @override
  Future<DownloadSettings> fetchSettings() async {
    final call = ++settingsCalls;
    final settings = await _fake.fetchSettings();
    await beforeFetchSettings?.call(call);
    return settings;
  }

  @override
  Future<void> saveSettings(DownloadSettings settings) async {
    saves.add(settings);
    savesInFlight++;
    if (savesInFlight > maxSavesInFlight) maxSavesInFlight = savesInFlight;
    try {
      await beforeSave?.call(saves.length, settings);
      await _fake.saveSettings(settings);
    } finally {
      savesInFlight--;
    }
  }

  @override
  Future<void> removePack(String packId) async {
    removes.add(packId);
    await beforeRemove?.call(removes.length, packId);
    await _fake.removePack(packId);
  }
}

/// A hook that fails the first [count] calls.
Future<void> Function(int call) failFirst(int count) =>
    (call) async => call <= count ? throw stubFailure : null;

/// A container with [downloadsControllerProvider] listened to (it is
/// auto-disposed), the way the screen holds it.
class DownloadsControllerHarness {
  DownloadsControllerHarness._(this.container, this.subscription);

  /// Opens the controller and lets the settings load ([settle] false stops
  /// before that).
  static Future<DownloadsControllerHarness> open({
    StubDownloads? downloads,
    FakeConfig config = FakeConfig.instant,
    bool settle = true,
  }) async {
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        if (downloads != null)
          downloadRepositoryProvider.overrideWithValue(downloads),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      downloadsControllerProvider,
      (_, _) {},
    );
    final harness = DownloadsControllerHarness._(container, subscription);
    if (settle) await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final ProviderSubscription<DownloadsState> subscription;

  DownloadsController get controller =>
      container.read(downloadsControllerProvider.notifier);

  DownloadsState get state => subscription.read();

  /// The controller is alive (it is auto-disposed once nothing listens).
  bool get exists => container.read(downloadsControllerProvider.exists);

  /// Stops listening, as leaving the screen does.
  void leave() => subscription.close();
}

/// A page to start from, so there is a route to go back to.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('start'));
}

/// Stands for My Materials: shows where it is.
class _Study extends StatelessWidget {
  const _Study();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('study'));
}

/// The screen in a router with the pages it leads to: a start page (text
/// "start") under it, and `/study` (text "study"), where back goes when
/// nothing is under the screen.
class DownloadsHarness {
  DownloadsHarness._(this.tester, this.router);

  final WidgetTester tester;
  final GoRouter router;

  /// Opens Downloads over the start page, or as the first page ([deepLink]).
  ///
  /// [bottomInset] is the system navigation bar, in dp. [settle] false stops
  /// after a couple of frames, to look at a loader.
  static Future<DownloadsHarness> open(
    WidgetTester tester, {
    Size size = const Size(428, 926),
    double textScale = 1,
    double bottomInset = 0,
    FakeConfig config = FakeConfig.instant,
    StubDownloads? downloads,
    List<Override> overrides = const [],
    bool deepLink = false,
    bool settle = true,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = GoRouter(
      initialLocation: deepLink ? Routes.downloads : '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const _Start()),
        GoRoute(path: Routes.study, builder: (_, _) => const _Study()),
        GoRoute(
          path: Routes.downloads,
          builder: (_, _) => const DownloadsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fakeConfigProvider.overrideWithValue(config),
          if (downloads != null)
            downloadRepositoryProvider.overrideWithValue(downloads),
          ...overrides,
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(textScale),
                padding: media.padding.copyWith(bottom: bottomInset),
                viewPadding: media.viewPadding.copyWith(bottom: bottomInset),
              ),
              child: child!,
            );
          },
        ),
      ),
    );
    if (!deepLink) {
      await tester.pumpAndSettle();
      unawaited(router.push(Routes.downloads));
    }
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
    return DownloadsHarness._(tester, router);
  }

  /// The app's container (the screen may be gone).
  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  /// The controller of the open screen. Do not read it after the screen was
  /// left: reading would start it again.
  DownloadsController get controller =>
      container.read(downloadsControllerProvider.notifier);

  DownloadsState get state => container.read(downloadsControllerProvider);

  /// The path of the page on top.
  String get location => router.state.uri.path;
}
