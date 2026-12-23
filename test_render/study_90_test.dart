import 'dart:async';

import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/downloads_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/downloads_pack_card.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/features/study/downloads_test_helpers.dart'
    show StubDownloads, stubFailure;
import 'render_harness.dart';

void main() {
  const screen = DownloadsScreen();

  testWidgets('90 downloads', (tester) async {
    await renderScreen(
      tester,
      'study/90_downloads',
      screen,
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
  });

  // States the design does not show (GAP-21): no reference, for a look only.
  testWidgets('90 downloads (no packs)', (tester) async {
    await renderScreen(
      tester,
      'study/90_downloads_empty',
      screen,
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.empty,
            latency: Duration.zero,
          ),
        ),
      ],
    );
  });

  testWidgets('90 downloads (error)', (tester) async {
    await renderScreen(
      tester,
      'study/90_downloads_error',
      screen,
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ),
      ],
    );
  });

  // Only the settings fail to load: a retry stands where the rows go.
  testWidgets('90 downloads (settings error)', (tester) async {
    final downloads = StubDownloads()
      ..beforeFetchSettings = (_) async => throw stubFailure;
    await renderScreen(
      tester,
      'study/90_downloads_settings_error',
      screen,
      overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
    );
  });

  // A toggle whose save failed: it went back and a notice stands above the note.
  testWidgets('90 downloads (save failed)', (tester) async {
    final downloads = StubDownloads()
      ..beforeSave = (_, _) async => throw stubFailure;
    await renderScreen(
      tester,
      'study/90_downloads_save_failed',
      screen,
      overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
      prepare: (tester) async {
        await tester.tap(find.byType(AppToggle).first);
        await tester.pumpAndSettle();
      },
    );
  });

  // The provisional remove sheet (the design has none): the first pack tapped.
  testWidgets('90 downloads (remove sheet)', (tester) async {
    await renderScreen(
      tester,
      'study/90_downloads_sheet',
      screen,
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      prepare: (tester) async {
        await tester.tap(find.byType(DownloadsPackCard).first);
        await tester.pumpAndSettle();
      },
    );
  });

  // ... while the removal runs.
  testWidgets('90 downloads (remove sheet, busy)', (tester) async {
    final gate = Completer<void>();
    final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
    await renderScreen(
      tester,
      'study/90_downloads_sheet_busy',
      screen,
      overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
      prepare: (tester) async {
        await tester.tap(find.byType(DownloadsPackCard).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove download'));
        await tester.pump();
      },
    );
  });

  // ... and after it failed.
  testWidgets('90 downloads (remove sheet, failed)', (tester) async {
    final downloads = StubDownloads()
      ..beforeRemove = (_, _) async => throw stubFailure;
    await renderScreen(
      tester,
      'study/90_downloads_sheet_failed',
      screen,
      overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
      prepare: (tester) async {
        await tester.tap(find.byType(DownloadsPackCard).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove download'));
        await tester.pumpAndSettle();
      },
    );
  });
}
