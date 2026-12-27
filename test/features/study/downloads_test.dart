import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_card.dart';
import 'package:classmeet/core/widgets/display/section_header.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/layout/app_tap_target.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/core/widgets/selection/app_toggle_row.dart';
import 'package:classmeet/data/models/offline_pack.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/application/downloads_controller.dart';
import 'package:classmeet/features/study/application/study_materials_providers.dart';
import 'package:classmeet/features/study/presentation/screens/downloads_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/classes_row.dart';
import 'package:classmeet/features/study/presentation/widgets/downloads_note.dart';
import 'package:classmeet/features/study/presentation/widgets/downloads_pack_card.dart';
import 'package:classmeet/features/study/presentation/widgets/downloads_remove_sheet.dart';
import 'package:classmeet/features/study/presentation/widgets/downloads_storage_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'downloads_test_helpers.dart';
import 'study_test_helpers.dart' as app;

const _megabyte = 1024 * 1024;

final _cards = find.byType(DownloadsPackCard);

Finder _card(String id) => find.byKey(ValueKey('download-pack-$id'));

/// The ids of the packs listed, top to bottom.
List<String> _listed(WidgetTester tester) => [
  for (final card in tester.widgetList<DownloadsPackCard>(_cards)) card.pack.id,
];

AppButton _button(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label));

AppToggle _toggle(WidgetTester tester, int index) =>
    tester.widget<AppToggle>(find.byType(AppToggle).at(index));

/// The sheet's own widgets (the list shows the same pack under it).
Finder _inSheet(Finder finder) =>
    find.descendant(of: find.byType(DownloadsRemoveSheet), matching: finder);

/// Whether any text [text] on screen had to be cut.
bool _cut(WidgetTester tester, String text) => tester
    .renderObjectList<RenderParagraph>(find.text(text))
    .any((paragraph) => paragraph.didExceedMaxLines);

/// Taps the scrim over the screen, which dismisses the sheet.
Future<void> _tapScrim(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 100));
  await tester.pumpAndSettle();
}

/// Opens the sheet of the pack [id] and taps "Remove download", without
/// waiting for the removal.
Future<void> _startRemoving(WidgetTester tester, String id) async {
  await tester.tap(_card(id));
  await tester.pumpAndSettle();
  await tester.tap(find.text(DownloadsRemoveSheet.removeLabel));
  await tester.pump();
}

OfflinePack _pack(String id, String title, {String contents = 'Reviewers'}) =>
    OfflinePack(
      id: id,
      title: title,
      contentsLabel: contents,
      sizeBytes: 5 * _megabyte,
    );

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('the copy helpers', () {
    test('the pack tones follow the position and repeat', () {
      expect(downloadsToneAt(0), ClassTone.sage);
      expect(downloadsToneAt(1), ClassTone.plume);
      expect(downloadsToneAt(2), ClassTone.sky);
      expect(downloadsToneAt(3), ClassTone.sage);
      expect(downloadsToneAt(7), ClassTone.plume);
    });

    test('the pack line is the contents, a dot and the size', () {
      expect(
        downloadsPackMeta(_pack('a', 'A', contents: 'Reviewers + 3 quizzes')),
        'Reviewers + 3 quizzes · 5 MB',
      );
    });

    test('the storage texts read as the design writes them', () {
      const usage = StorageUsage(
        usedBytes: 120 * _megabyte,
        totalBytes: 500 * _megabyte,
      );
      expect(DownloadsStorageCard.amountLabel(usage), '120 MB / 500 MB');
      expect(DownloadsStorageCard.valueLabel(usage), '120 MB of 500 MB used');
      expect(
        DownloadsStorageCard.amountLabel(
          const StorageUsage(usedBytes: 0, totalBytes: 500 * _megabyte),
        ),
        '0 B / 500 MB',
      );
    });
  });

  group('DownloadsController: the settings', () {
    test('load by themselves', () async {
      final downloads = StubDownloads();
      final h = await DownloadsControllerHarness.open(
        downloads: downloads,
        settle: false,
      );
      expect(h.state.settingsStatus, DownloadSettingsStatus.loading);

      await pumpEventQueue();
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
      expect(h.state.settings.wifiOnly, isTrue);
      expect(h.state.settings.autoDownload, isTrue);
      expect(h.state.saveFailed, isFalse);
      expect(downloads.settingsCalls, 1);
    });

    test('come back as they were saved', () async {
      final downloads = StubDownloads();
      await downloads.saveSettings(
        const DownloadSettings(wifiOnly: false, autoDownload: false),
      );
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      expect(h.state.settings.wifiOnly, isFalse);
      expect(h.state.settings.autoDownload, isFalse);
    });

    test('a failed load says so, and reloadSettings loads again', () async {
      final downloads = StubDownloads()..beforeFetchSettings = failFirst(1);
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      expect(h.state.settingsStatus, DownloadSettingsStatus.failed);

      h.controller.reloadSettings();
      expect(h.state.settingsStatus, DownloadSettingsStatus.loading);
      await pumpEventQueue();
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
      expect(downloads.settingsCalls, 2);
    });

    test('the answer of an older load does not replace a newer one', () async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeFetchSettings = (call) => gates[call - 1].future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      expect(downloads.settingsCalls, 1, reason: 'the first load is held');

      // The settings change behind its back, and are loaded again.
      await downloads.saveSettings(const DownloadSettings(wifiOnly: false));
      h.controller.reloadSettings();
      await pumpEventQueue();
      expect(downloads.settingsCalls, 2);
      gates[1].complete();
      await pumpEventQueue();
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
      expect(h.state.settings.wifiOnly, isFalse);

      // The first load answers last, with the old values.
      gates[0].complete();
      await pumpEventQueue();
      expect(h.state.settings.wifiOnly, isFalse, reason: 'the old answer');
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
    });

    test('a toggle shows at once and is saved in the background', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      h.controller.setWifiOnly(false);
      expect(h.state.settings.wifiOnly, isFalse, reason: 'at once');
      expect(h.state.settings.autoDownload, isTrue);
      expect(downloads.saves, hasLength(1));
      expect(downloads.saves.single.wifiOnly, isFalse);
      expect(downloads.saves.single.autoDownload, isTrue);

      gate.complete();
      await pumpEventQueue();
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
      expect(h.state.settings.wifiOnly, isFalse);
      expect(h.state.saveFailed, isFalse);
    });

    test('the other toggle saves on its own', () async {
      final downloads = StubDownloads();
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setAutoDownload(false);
      await pumpEventQueue();
      final saved = await downloads.fetchSettings();
      expect(saved.autoDownload, isFalse);
      expect(saved.wifiOnly, isTrue);
      expect(h.state.settings.autoDownload, isFalse);
    });

    test('nothing changes until the settings have loaded', () async {
      final downloads = StubDownloads();
      final h = await DownloadsControllerHarness.open(
        downloads: downloads,
        settle: false,
      );
      h.controller.setWifiOnly(false);
      expect(h.state.settings.wifiOnly, isTrue);
      await pumpEventQueue();
      expect(downloads.saves, isEmpty);
      expect(h.state.settings.wifiOnly, isTrue);
    });

    test('a failed save puts the toggle back and says so', () async {
      final downloads = StubDownloads()
        ..beforeSave = (_, _) async => throw stubFailure;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      h.controller.setWifiOnly(false);
      expect(h.state.settings.wifiOnly, isFalse);
      await pumpEventQueue();
      expect(h.state.settings.wifiOnly, isTrue, reason: 'rolled back');
      expect(h.state.settings.autoDownload, isTrue);
      expect(h.state.saveFailed, isTrue);
      expect(downloads.saves, hasLength(1));
      expect((await downloads.fetchSettings()).wifiOnly, isTrue);
    });

    test('the notice can be dismissed', () async {
      final downloads = StubDownloads()
        ..beforeSave = (_, _) async => throw stubFailure;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);
      await pumpEventQueue();
      expect(h.state.saveFailed, isTrue);

      h.controller.dismissSaveFailure();
      expect(h.state.saveFailed, isFalse);
      expect(h.state.settings.wifiOnly, isTrue, reason: 'still rolled back');
    });

    test('the next save that works clears the notice', () async {
      final downloads = StubDownloads()
        ..beforeSave = (call, _) async => call == 1 ? throw stubFailure : null;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);
      await pumpEventQueue();
      expect(h.state.saveFailed, isTrue);

      h.controller.setWifiOnly(false);
      await pumpEventQueue();
      expect(h.state.saveFailed, isFalse);
      expect(h.state.settings.wifiOnly, isFalse);
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
    });

    test('the notice stays while the saves keep failing', () async {
      final downloads = StubDownloads()
        ..beforeSave = (_, _) async => throw stubFailure;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);
      await pumpEventQueue();
      h.controller.setAutoDownload(false);
      await pumpEventQueue();
      expect(h.state.saveFailed, isTrue);
      expect(h.state.settings.wifiOnly, isTrue);
      expect(h.state.settings.autoDownload, isTrue);
      expect(downloads.saves, hasLength(2));
    });

    test('two quick toggles are both saved, one save at a time', () async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeSave = (call, _) => gates[call - 1].future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      h.controller.setWifiOnly(false);
      h.controller.setAutoDownload(false);
      expect(h.state.settings.wifiOnly, isFalse);
      expect(h.state.settings.autoDownload, isFalse);
      await pumpEventQueue();
      expect(downloads.saves, hasLength(1), reason: 'the second waits');

      gates[0].complete();
      await pumpEventQueue();
      expect(downloads.saves, hasLength(2));
      expect(downloads.saves[1].wifiOnly, isFalse);
      expect(downloads.saves[1].autoDownload, isFalse);

      gates[1].complete();
      await pumpEventQueue();
      final saved = await downloads.fetchSettings();
      expect(saved.wifiOnly, isFalse);
      expect(saved.autoDownload, isFalse);
      expect(h.state.saveFailed, isFalse);
      expect(downloads.maxSavesInFlight, 1);
    });

    test('a late failure of an older save does not undo a newer one', () async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeSave = (call, _) => gates[call - 1].future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      h.controller.setWifiOnly(false); // save 1, held
      h.controller.setAutoDownload(false); // changed while it runs
      gates[0].completeError(stubFailure); // save 1 fails, late
      await pumpEventQueue();

      // The toggle that save was for goes back; the newer one stays and is
      // what the next save sends.
      expect(h.state.settings.wifiOnly, isTrue);
      expect(h.state.settings.autoDownload, isFalse);
      expect(h.state.saveFailed, isTrue);
      expect(downloads.saves, hasLength(2));
      expect(downloads.saves[1].wifiOnly, isTrue);
      expect(downloads.saves[1].autoDownload, isFalse);

      gates[1].complete();
      await pumpEventQueue();
      final saved = await downloads.fetchSettings();
      expect(saved.wifiOnly, isTrue);
      expect(saved.autoDownload, isFalse);
      expect(h.state.settings.autoDownload, isFalse);
      expect(
        h.state.saveFailed,
        isTrue,
        reason: 'the failure of this run is still to be read',
      );
    });

    test(
      'a switch put back while its save runs saves the last value',
      () async {
        final gates = [Completer<void>(), Completer<void>()];
        final downloads = StubDownloads()
          ..beforeSave = (call, _) => gates[call - 1].future;
        final h = await DownloadsControllerHarness.open(downloads: downloads);

        h.controller.setWifiOnly(false);
        h.controller.setWifiOnly(true);
        gates[0].complete();
        await pumpEventQueue();
        expect(downloads.saves, hasLength(2));
        expect(downloads.saves[0].wifiOnly, isFalse);
        expect(downloads.saves[1].wifiOnly, isTrue);

        gates[1].complete();
        await pumpEventQueue();
        expect((await downloads.fetchSettings()).wifiOnly, isTrue);
        expect(h.state.settings.wifiOnly, isTrue);
      },
    );

    test('an older save of a switch put back fails without a change', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      h.controller.setWifiOnly(false);
      h.controller.setWifiOnly(true);
      gate.completeError(stubFailure);
      await pumpEventQueue();
      expect(h.state.settings.wifiOnly, isTrue);
      expect(downloads.saves, hasLength(1), reason: 'nothing left to send');
      expect((await downloads.fetchSettings()).wifiOnly, isTrue);
    });

    test('reloadSettings waits while a save runs', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);

      h.controller.reloadSettings();
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
      expect(h.state.settings.wifiOnly, isFalse);
      expect(downloads.settingsCalls, 1);

      gate.complete();
      await pumpEventQueue();
      expect(h.state.settings.wifiOnly, isFalse);
    });

    test('reloadAll reloads the packs, the storage and the settings', () async {
      final downloads = StubDownloads();
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      await h.container.read(studyPacksProvider.future);
      await h.container.read(studyStorageProvider.future);
      expect(downloads.packsCalls, 1);
      expect(downloads.storageCalls, 1);
      expect(downloads.settingsCalls, 1);

      h.controller.reloadAll();
      await pumpEventQueue();
      await h.container.read(studyPacksProvider.future);
      await h.container.read(studyStorageProvider.future);
      expect(downloads.packsCalls, 2);
      expect(downloads.storageCalls, 2);
      expect(downloads.settingsCalls, 2);
      expect(h.state.settingsStatus, DownloadSettingsStatus.ready);
    });
  });

  group('DownloadsController: removing a pack', () {
    test('removes it and reloads the packs and the storage', () async {
      final downloads = StubDownloads();
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      expect(await h.container.read(studyPacksProvider.future), hasLength(3));
      final before = await h.container.read(studyStorageProvider.future);
      expect(before.usedBytes, 120 * _megabyte);

      expect(await h.controller.removePack(firstPackId), isTrue);
      expect(downloads.removes, [firstPackId]);
      expect(h.state.removing, isEmpty);
      expect(h.state.removeFailed, isEmpty);
      expect(h.state.removed, {firstPackId});

      final packs = await h.container.read(studyPacksProvider.future);
      expect(packs.map((p) => p.id), [secondPackId, thirdPackId]);
      final after = await h.container.read(studyStorageProvider.future);
      expect(after.usedBytes, 72 * _megabyte);
      expect(downloads.packsCalls, 2);
      expect(downloads.storageCalls, 2);
    });

    test(
      'a second call while it runs, or after it worked, asks nothing',
      () async {
        final gate = Completer<void>();
        final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
        final h = await DownloadsControllerHarness.open(downloads: downloads);

        final first = h.controller.removePack(firstPackId);
        expect(h.state.removing, {firstPackId});
        expect(await h.controller.removePack(firstPackId), isFalse);
        expect(downloads.removes, hasLength(1));

        gate.complete();
        expect(await first, isTrue);
        expect(h.state.removing, isEmpty);
        expect(await h.controller.removePack(firstPackId), isFalse);
        expect(downloads.removes, hasLength(1));
      },
    );

    test(
      'a failure says so, reloads nothing, and can be tried again',
      () async {
        final downloads = StubDownloads()
          ..beforeRemove = (call, _) async =>
              call == 1 ? throw stubFailure : null;
        final h = await DownloadsControllerHarness.open(downloads: downloads);
        await h.container.read(studyPacksProvider.future);

        expect(await h.controller.removePack(firstPackId), isFalse);
        expect(h.state.removeFailed, {firstPackId});
        expect(h.state.removing, isEmpty);
        expect(h.state.removed, isEmpty);
        expect(await h.container.read(studyPacksProvider.future), hasLength(3));
        expect(downloads.packsCalls, 1, reason: 'nothing changed to reload');

        expect(await h.controller.removePack(firstPackId), isTrue);
        expect(h.state.removeFailed, isEmpty, reason: 'cleared by the new try');
        expect(h.state.removed, {firstPackId});
        expect(await h.container.read(studyPacksProvider.future), hasLength(2));
      },
    );

    test('forgets a failure when asked to', () async {
      final downloads = StubDownloads()
        ..beforeRemove = (_, _) async => throw stubFailure;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      await h.controller.removePack(firstPackId);
      await h.controller.removePack(secondPackId);
      expect(h.state.removeFailed, {firstPackId, secondPackId});

      h.controller.clearRemoveFailure(firstPackId);
      expect(h.state.removeFailed, {secondPackId});
    });

    test('two packs can be removed at the same time', () async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeRemove = (call, _) => gates[call - 1].future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);

      final first = h.controller.removePack(firstPackId);
      final second = h.controller.removePack(secondPackId);
      expect(h.state.removing, {firstPackId, secondPackId});

      gates[1].complete();
      expect(await second, isTrue);
      expect(h.state.removing, {firstPackId});
      gates[0].complete();
      expect(await first, isTrue);
      expect(h.state.removing, isEmpty);
      expect(h.state.removed, {firstPackId, secondPackId});
      final packs = await h.container.read(studyPacksProvider.future);
      expect(packs.map((p) => p.id), [thirdPackId]);
    });
  });

  group('DownloadsController: leaving', () {
    test('while the settings load drops the answer', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()
        ..beforeFetchSettings = (_) => gate.future;
      final h = await DownloadsControllerHarness.open(
        downloads: downloads,
        settle: false,
      );
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse, reason: 'auto-disposed');

      gate.complete();
      await pumpEventQueue(); // nothing throws
    });

    test('while the settings load drops a failure too', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()
        ..beforeFetchSettings = (_) => gate.future;
      final h = await DownloadsControllerHarness.open(
        downloads: downloads,
        settle: false,
      );
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse);

      gate.completeError(stubFailure);
      await pumpEventQueue(); // nothing throws
    });

    test('while a save runs does not lose it, and does not throw', () async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);

      h.leave();
      await pumpEventQueue();
      expect(h.exists, isTrue, reason: 'kept alive until the save is done');

      gate.complete();
      await pumpEventQueue();
      expect(h.exists, isFalse);
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
    });

    test('while a save runs finishes the change made meanwhile too', () async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeSave = (call, _) => gates[call - 1].future;
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);
      h.controller.setAutoDownload(false);
      h.leave();

      gates[0].complete();
      await pumpEventQueue();
      expect(h.exists, isTrue);
      gates[1].complete();
      await pumpEventQueue();
      expect(h.exists, isFalse);
      final saved = await downloads.fetchSettings();
      expect(saved.wifiOnly, isFalse);
      expect(saved.autoDownload, isFalse);
    });

    test(
      'while a removal runs does not lose it, and reloads the lists',
      () async {
        final gate = Completer<void>();
        final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
        final h = await DownloadsControllerHarness.open(downloads: downloads);
        expect(await h.container.read(studyPacksProvider.future), hasLength(3));
        await h.container.read(studyStorageProvider.future);

        final removal = h.controller.removePack(firstPackId);
        h.leave();
        await pumpEventQueue();
        expect(h.exists, isTrue, reason: 'kept alive until it is done');

        gate.complete();
        expect(await removal, isTrue);
        await pumpEventQueue();
        expect(h.exists, isFalse);

        // Nobody watched the lists, and they are not the old ones.
        final packs = await h.container.read(studyPacksProvider.future);
        expect(packs.map((p) => p.id), [secondPackId, thirdPackId]);
        final usage = await h.container.read(studyStorageProvider.future);
        expect(usage.usedBytes, 72 * _megabyte);
      },
    );

    test('a closed container throws nothing when the answers arrive', () async {
      final loadGate = Completer<void>();
      final saveGate = Completer<void>();
      final removeGate = Completer<void>();
      final downloads = StubDownloads();
      downloads.beforeSave = (_, _) => saveGate.future;
      downloads.beforeRemove = (_, _) => removeGate.future;
      final loadingDownloads = StubDownloads();
      loadingDownloads.beforeFetchSettings = (_) => loadGate.future;
      final loading = await DownloadsControllerHarness.open(
        downloads: loadingDownloads,
        settle: false,
      );
      final h = await DownloadsControllerHarness.open(downloads: downloads);
      h.controller.setWifiOnly(false);
      final removal = h.controller.removePack(firstPackId);

      loading.container.dispose();
      h.container.dispose();
      loadGate.complete();
      saveGate.complete();
      removeGate.complete();
      expect(await removal, isFalse);
      await pumpEventQueue(); // nothing throws
    });
  });

  group('DownloadsScreen: the page', () {
    testWidgets('shows the design copy, the three packs and both toggles', (
      tester,
    ) async {
      await DownloadsHarness.open(tester);
      expect(find.text('Downloads'), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);

      expect(find.text('Storage used'), findsOneWidget);
      expect(find.text('120 MB / 500 MB'), findsOneWidget);
      expect(find.text('Downloaded packs'), findsOneWidget);
      expect(_listed(tester), [firstPackId, secondPackId, thirdPackId]);
      for (final title in packTitles) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Reviewers + 3 quizzes · 48 MB'), findsOneWidget);
      expect(find.text('2 reviewers + flashcards · 30 MB'), findsOneWidget);
      expect(find.text('1 reviewer · 22 MB'), findsOneWidget);

      expect(find.text('Download on Wi-Fi only'), findsOneWidget);
      expect(find.text('Avoid using mobile data'), findsOneWidget);
      expect(find.text('Auto-download new reviewers'), findsOneWidget);
      expect(
        find.text('Save new course materials automatically'),
        findsOneWidget,
      );
      expect(_toggle(tester, 0).value, isTrue);
      expect(_toggle(tester, 1).value, isTrue);

      expect(find.text(DownloadsNote.text), findsOneWidget);
      expect(
        DownloadsNote.text,
        'Downloaded reviewers can be read offline. AI explanations and score '
        'syncing may require an internet connection.',
      );
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
    });

    testWidgets('lays out as the design does at 428', (tester) async {
      await DownloadsHarness.open(tester);
      Rect rect(Finder finder) => tester.getRect(finder);

      // Under the 48 high bar: padding 16, the storage card 78 high, gap 16.
      final storage = rect(find.byType(DownloadsStorageCard));
      expect(storage.left, 16);
      expect(storage.top, 48 + 16);
      expect(storage.size, const Size(396, 78));

      // "Downloaded packs" 28 high, then 16, then 3 cards 80 high 8 apart.
      final heading = rect(find.byType(SectionHeader));
      expect(heading.top, storage.bottom + 16);
      expect(heading.size, const Size(396, 28));
      final cards = [for (var i = 0; i < 3; i++) rect(_cards.at(i))];
      expect(cards.first.top, heading.bottom + 16);
      for (final card in cards) {
        expect(card.size, const Size(396, 80));
        expect(card.left, 16);
      }
      expect(cards[1].top - cards[0].bottom, 8);
      expect(cards[2].top - cards[1].bottom, 8);

      // 16 under the packs, a 1 high line, 16, the rows.
      final divider = rect(find.byKey(const ValueKey('downloads-divider')));
      expect(divider.top, cards.last.bottom + 16);
      expect(divider.size, const Size(396, 1));
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byKey(const ValueKey('downloads-divider')),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        AppColors.grey200,
      );
      final rows = [
        for (var i = 0; i < 2; i++) rect(find.byType(AppToggleRow).at(i)),
      ];
      expect(rows[0].top, divider.bottom + 16);
      for (final row in rows) {
        expect(row.size, const Size(396, 40));
      }
      expect(rows[1].top - rows[0].bottom, 16);

      // The toggle sits at the end of its row, centred on it.
      for (var i = 0; i < 2; i++) {
        final toggle = rect(find.byType(AppToggle).at(i));
        expect(toggle.size, const Size(44, 24));
        expect(toggle.right, 428 - 16);
        expect(toggle.center.dy, rows[i].center.dy);
      }

      // The note: 60 high, 16 under the second row.
      final note = rect(find.byType(DownloadsNote));
      expect(note.top, rows[1].bottom + 16);
      expect(note.size, const Size(396, 60));
    });

    testWidgets('lays out a pack card as the design does', (tester) async {
      await DownloadsHarness.open(tester);
      final card = tester.getRect(_cards.first);
      final icons = find.descendant(
        of: _cards.first,
        matching: find.byType(Icon),
      );

      // 1 border + 16 padding, then the 40 tile with its 24 icon centred in
      // it, and 10 before the text.
      final tile = tester.getRect(
        find.descendant(
          of: _cards.first,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == ClassTone.sage.tile,
          ),
        ),
      );
      expect(tile.size, const Size.square(40));
      expect(tile.left, card.left + 17);
      expect(tile.center.dy, card.center.dy);
      final glyph = tester.getRect(icons.first);
      expect(glyph.size, const Size.square(24));
      expect(glyph.center, tile.center);

      final title = tester.getRect(find.text(packTitles.first));
      final meta = tester.getRect(find.text('Reviewers + 3 quizzes · 48 MB'));
      expect(title.left, tile.right + 10);
      expect(title.height, 28);
      expect(meta.height, 14);
      expect(meta.top - title.bottom, 4);
      expect(meta.left, title.left);
      // The two lines (46) are centred on the card, as the tile is.
      expect((title.top + meta.bottom) / 2, closeTo(card.center.dy, 0.01));

      // The 24 chevron is centred in a 40 slot at the end of the row.
      final chevron = tester.getRect(icons.last);
      expect(chevron.size, const Size.square(24));
      expect(chevron.right, card.right - 17 - 8);
      expect(chevron.center.dy, card.center.dy);
    });

    testWidgets('the storage bar follows the data, in the card\'s colours', (
      tester,
    ) async {
      await DownloadsHarness.open(tester);
      final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
      expect(bar.value, 120 / 500, reason: 'the data, not the design\'s 37 %');
      expect(bar.flatFill, isTrue);
      expect(bar.segments, isNull);
      expect(bar.color, AppColors.sage500);
      expect(bar.trackColor, AppColors.grey200);
      expect(tester.getSize(find.byType(AppProgressBar)).height, 8);

      final fill = tester.getSize(find.byKey(const ValueKey('progress-fill')));
      final track = tester.getSize(find.byType(AppProgressBar));
      expect(fill.width, closeTo(track.width * 0.24, 0.01));
    });

    testWidgets('the packs wear Sage, Plume and Sky in turn', (tester) async {
      await DownloadsHarness.open(tester);
      for (final (i, tone) in [
        ClassTone.sage,
        ClassTone.plume,
        ClassTone.sky,
      ].indexed) {
        final tile = find.descendant(
          of: _cards.at(i),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == tone.tile,
          ),
        );
        expect(tile, findsOneWidget, reason: 'tile $i');
        expect(tester.getSize(tile), const Size.square(40));
        final icon = tester.widget<Icon>(
          find.descendant(of: tile, matching: find.byType(Icon)),
        );
        expect(icon.color, tone.glyph, reason: 'glyph $i');
        expect(icon.size, 24);
      }
    });

    testWidgets('texts and surfaces use the design colours', (tester) async {
      await DownloadsHarness.open(tester);
      Color? colorOf(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;
      expect(colorOf('Storage used'), AppColors.grey900);
      expect(colorOf('120 MB / 500 MB'), AppColors.grey500);
      expect(colorOf('Downloaded packs'), AppColors.grey900);
      expect(colorOf(packTitles.first), AppColors.grey900);
      expect(colorOf('Reviewers + 3 quizzes · 48 MB'), AppColors.grey400);
      expect(colorOf('Download on Wi-Fi only'), AppColors.grey900);
      expect(colorOf('Avoid using mobile data'), AppColors.grey500);
      expect(colorOf(DownloadsNote.text), AppColors.sky700);

      final storageCard = tester.widget<AppCard>(
        find.descendant(
          of: find.byType(DownloadsStorageCard),
          matching: find.byType(AppCard),
        ),
      );
      expect(storageCard.color, AppColors.grey50);
      expect(storageCard.borderColor, AppColors.grey300);
      expect(storageCard.onTap, isNull);
      final packCard = tester.widget<AppCard>(
        find.descendant(of: _cards.first, matching: find.byType(AppCard)),
      );
      expect(packCard.onTap, isNotNull);
      expect(packCard.color, AppColors.grey50);
      expect(packCard.borderColor, AppColors.grey300);

      final note = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(DownloadsNote),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((note.decoration as BoxDecoration).color, AppColors.sky50);
    });

    testWidgets('the packs that are left take the first tones in turn', (
      tester,
    ) async {
      await DownloadsHarness.open(tester, downloads: StubDownloads());
      await _startRemoving(tester, firstPackId);
      await tester.pumpAndSettle();
      // The tones follow the position: the old second pack is first now.
      expect(_listed(tester), [secondPackId, thirdPackId]);
      for (final (i, tone) in [ClassTone.sage, ClassTone.plume].indexed) {
        final tile = find.descendant(
          of: _cards.at(i),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == tone.tile,
          ),
        );
        expect(tile, findsOneWidget, reason: 'tile $i');
      }
    });
  });

  group('DownloadsScreen: the remove sheet', () {
    testWidgets('a pack opens the sheet; Keep closes it and removes nothing', (
      tester,
    ) async {
      final downloads = StubDownloads();
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.text('CSC126 · Midterm pack'));
      await tester.pumpAndSettle();

      expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
      expect(find.text(DownloadsRemoveSheet.title), findsOneWidget);
      // The pack: its title, contents and size.
      expect(_inSheet(find.text('CSC126 · Midterm pack')), findsOneWidget);
      expect(
        _inSheet(find.text('2 reviewers + flashcards · 30 MB')),
        findsOneWidget,
      );
      expect(find.text(DownloadsRemoveSheet.note), findsOneWidget);

      final remove = _button(tester, 'Remove download');
      expect(remove.style, AppButtonStyle.filled);
      expect(remove.tone, AppButtonTone.sage);
      expect(remove.size, AppButtonSize.large);
      expect(remove.onPressed, isNotNull);
      final keep = _button(tester, 'Keep');
      expect(keep.style, AppButtonStyle.outline);
      expect(keep.tone, AppButtonTone.neutral);
      expect(keep.size, AppButtonSize.large);
      expect(keep.onPressed, isNotNull);
      expect(find.byType(AppAlert), findsNothing);

      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
      expect(downloads.removes, isEmpty);
      expect(_listed(tester), [firstPackId, secondPackId, thirdPackId]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dismissing the sheet removes nothing', (tester) async {
      final downloads = StubDownloads();
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(_card(thirdPackId));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsOneWidget);

      await _tapScrim(tester);
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
      expect(downloads.removes, isEmpty);
      expect(_listed(tester), hasLength(3));
    });

    testWidgets(
      'Remove download removes it and updates the list and the storage',
      (tester) async {
        final downloads = StubDownloads();
        await DownloadsHarness.open(tester, downloads: downloads);
        await tester.tap(_card(firstPackId));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove download'));
        await tester.pumpAndSettle();

        expect(find.byType(DownloadsRemoveSheet), findsNothing);
        expect(downloads.removes, [firstPackId]);
        expect(_listed(tester), [secondPackId, thirdPackId]);
        expect(find.text(packTitles.first), findsNothing);
        // 120 MB less the 48 MB pack.
        expect(find.text('72 MB / 500 MB'), findsOneWidget);
        expect(find.text('120 MB / 500 MB'), findsNothing);
        final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
        expect(bar.value, 72 / 500);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('while it runs the buttons wait and the label says so', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await _startRemoving(tester, firstPackId);

      expect(find.text('Removing…'), findsOneWidget);
      expect(find.text('Remove download'), findsNothing);
      expect(_button(tester, 'Removing…').onPressed, isNull);
      expect(_button(tester, 'Keep').onPressed, isNull);
      expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
      expect(_listed(tester), hasLength(3), reason: 'not gone yet');

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
      expect(_listed(tester), [secondPackId, thirdPackId]);
    });

    testWidgets('a double tap removes once', (tester) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();

      final remove = find.text('Remove download');
      await tester.tap(remove);
      // The second tap lands before the sheet has rebuilt as busy.
      await tester.tap(remove, warnIfMissed: false);
      await tester.pump();
      expect(downloads.removes, hasLength(1));
      expect(_button(tester, 'Removing…').onPressed, isNull);

      await tester.tap(find.text('Removing…'), warnIfMissed: false);
      await tester.pump();
      expect(downloads.removes, hasLength(1));

      gate.complete();
      await tester.pumpAndSettle();
      expect(downloads.removes, hasLength(1));
      expect(_listed(tester), [secondPackId, thirdPackId]);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a failure keeps the sheet open with a notice, and can be retried',
      (tester) async {
        final downloads = StubDownloads()
          ..beforeRemove = (call, _) async =>
              call == 1 ? throw stubFailure : null;
        await DownloadsHarness.open(tester, downloads: downloads);
        await tester.tap(_card(firstPackId));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove download'));
        await tester.pumpAndSettle();

        expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
        final alert = tester.widget<AppAlert>(find.byType(AppAlert));
        expect(alert.title, DownloadsRemoveSheet.failedTitle);
        expect(alert.message, DownloadsRemoveSheet.failedMessage);
        expect(alert.tone, AppAlertTone.error);
        expect(_button(tester, 'Remove download').onPressed, isNotNull);
        expect(_button(tester, 'Keep').onPressed, isNotNull);
        expect(_listed(tester), hasLength(3));
        expect(find.text('120 MB / 500 MB'), findsOneWidget);

        await tester.tap(find.text('Remove download'));
        await tester.pumpAndSettle();
        expect(downloads.removes, [firstPackId, firstPackId]);
        expect(find.byType(DownloadsRemoveSheet), findsNothing);
        expect(find.byType(AppAlert), findsNothing);
        expect(_listed(tester), [secondPackId, thirdPackId]);
      },
    );

    testWidgets('a failure does not follow to another pack, or come back', (
      tester,
    ) async {
      final downloads = StubDownloads()
        ..beforeRemove = (call, _) async =>
            call == 1 ? throw stubFailure : null;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove download'));
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      await tester.tap(_card(secondPackId));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing, reason: 'a fresh sheet');
    });

    testWidgets('dismissing it while it runs still removes the pack', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await _startRemoving(tester, firstPackId);
      await _tapScrim(tester);
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
      expect(_listed(tester), hasLength(3), reason: 'still running');

      gate.complete();
      await tester.pumpAndSettle();
      expect(_listed(tester), [secondPackId, thirdPackId]);
      expect(find.text('72 MB / 500 MB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a sheet opened again meanwhile waits, and closes when it is done',
      (tester) async {
        final gate = Completer<void>();
        final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
        await DownloadsHarness.open(tester, downloads: downloads);
        await _startRemoving(tester, firstPackId);
        await _tapScrim(tester);

        await tester.tap(_card(firstPackId));
        await tester.pumpAndSettle();
        expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
        expect(_button(tester, 'Removing…').onPressed, isNull);
        expect(downloads.removes, hasLength(1));

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(DownloadsRemoveSheet), findsNothing);
        expect(_listed(tester), [secondPackId, thirdPackId]);
        expect(downloads.removes, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'a removal that ends as the sheet slides away keeps the screen',
      (tester) async {
        final gate = Completer<void>();
        final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
        final h = await DownloadsHarness.open(tester, downloads: downloads);
        await _startRemoving(tester, firstPackId);

        // Dismissed, and still on its way out when the removal is done: the
        // sheet must not pop once more, which would take the screen with it.
        await tester.tapAt(const Offset(10, 100));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.byType(DownloadsRemoveSheet),
          findsOneWidget,
          reason: 'sliding',
        );
        gate.complete();
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DownloadsRemoveSheet), findsNothing);
        expect(find.byType(DownloadsScreen), findsOneWidget);
        expect(h.location, Routes.downloads);
        expect(_listed(tester), [secondPackId, thirdPackId]);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('leaving the screen while it runs still removes the pack', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
      final h = await DownloadsHarness.open(tester, downloads: downloads);
      await h.container.read(studyPacksProvider.future);
      await _startRemoving(tester, firstPackId);
      await _tapScrim(tester);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(find.byType(DownloadsScreen), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(downloads.removes, [firstPackId]);
      // The lists were reloaded, though nothing shows them now.
      final packs = await h.container.read(studyPacksProvider.future);
      expect(packs.map((p) => p.id), [secondPackId, thirdPackId]);
      final usage = await h.container.read(studyStorageProvider.future);
      expect(usage.usedBytes, 72 * _megabyte);
    });

    testWidgets('a removed pack leaves the list before the lists reload', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads();
      await DownloadsHarness.open(tester, downloads: downloads);
      // The reload that follows the removal is slow.
      downloads.beforeFetchPacks = (_) => gate.future;
      downloads.beforeFetchStorage = (_) => gate.future;

      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove download'));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsNothing);
      expect(find.byType(AppLoader), findsNothing, reason: 'no loader flash');
      expect(_listed(tester), [secondPackId, thirdPackId], reason: 'gone');
      expect(find.text('120 MB / 500 MB'), findsOneWidget, reason: 'old');

      gate.complete();
      await tester.pumpAndSettle();
      expect(_listed(tester), [secondPackId, thirdPackId]);
      expect(find.text('72 MB / 500 MB'), findsOneWidget);
    });

    testWidgets('the last pack removed leaves the empty state', (tester) async {
      await DownloadsHarness.open(tester, downloads: StubDownloads());
      for (final id in [firstPackId, secondPackId, thirdPackId]) {
        await tester.tap(_card(id));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove download'));
        await tester.pumpAndSettle();
      }
      expect(_cards, findsNothing);
      expect(find.text(DownloadsScreen.emptyTitle), findsOneWidget);
      // What is left of the 120 MB is not a pack (the fake's cache).
      expect(find.text('20 MB / 500 MB'), findsOneWidget);
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(find.byType(DownloadsNote), findsOneWidget);
    });

    testWidgets('fits at 360 with larger text', (tester) async {
      await DownloadsHarness.open(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        downloads: StubDownloads(),
      );
      await tester.tap(_card(secondPackId));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadsRemoveSheet), findsOneWidget);
      expect(find.text('Remove download'), findsOneWidget);
      expect(find.text('Keep'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Both buttons are on screen.
      final screen = tester.getRect(find.byType(MaterialApp));
      expect(
        tester.getRect(find.widgetWithText(AppButton, 'Keep')).bottom,
        lessThanOrEqualTo(screen.bottom),
      );
    });
  });

  group('DownloadsScreen: the settings', () {
    testWidgets('a toggle shows at once and is saved', (tester) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);

      await tester.tap(find.byType(AppToggle).first);
      await tester.pump();
      expect(_toggle(tester, 0).value, isFalse, reason: 'at once');
      expect(_toggle(tester, 1).value, isTrue);
      expect(downloads.saves.single.wifiOnly, isFalse);
      expect(find.byType(AppAlert), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(_toggle(tester, 0).value, isFalse);
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
    });

    testWidgets(
      'both toggles are saved and show again when the screen reopens',
      (tester) async {
        final downloads = StubDownloads();
        final h = await DownloadsHarness.open(tester, downloads: downloads);
        await tester.tap(find.byType(AppToggle).at(0));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppToggle).at(1));
        await tester.pumpAndSettle();
        expect(_toggle(tester, 0).value, isFalse);
        expect(_toggle(tester, 1).value, isFalse);

        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.text('start'), findsOneWidget);

        unawaited(h.router.push(Routes.downloads));
        await tester.pumpAndSettle();
        expect(find.byType(DownloadsScreen), findsOneWidget);
        expect(_toggle(tester, 0).value, isFalse);
        expect(_toggle(tester, 1).value, isFalse);
        expect(downloads.settingsCalls, 2, reason: 'loaded again');
      },
    );

    testWidgets('a failed save puts the toggle back and shows a notice', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.byType(AppToggle).at(1));
      await tester.pump();
      expect(_toggle(tester, 1).value, isFalse);

      gate.completeError(stubFailure);
      await tester.pumpAndSettle();
      expect(_toggle(tester, 1).value, isTrue, reason: 'rolled back');
      expect(_toggle(tester, 0).value, isTrue);
      final alert = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(alert.title, DownloadsScreen.saveFailedTitle);
      expect(alert.message, DownloadsScreen.saveFailedMessage);
      expect(alert.tone, AppAlertTone.error);
      // Under the two rows and above the note.
      final rows = tester.getRect(find.byType(AppToggleRow).last);
      final notice = tester.getRect(find.byType(AppAlert));
      final note = tester.getRect(find.byType(DownloadsNote));
      expect(notice.top, rows.bottom + 16);
      expect(note.top, notice.bottom + 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the notice can be dismissed', (tester) async {
      final downloads = StubDownloads()
        ..beforeSave = (_, _) async => throw stubFailure;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.byType(AppToggle).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
      expect(_toggle(tester, 0).value, isTrue);
    });

    testWidgets('the next toggle that is saved clears the notice', (
      tester,
    ) async {
      final downloads = StubDownloads()
        ..beforeSave = (call, _) async => call == 1 ? throw stubFailure : null;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.byType(AppToggle).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);

      await tester.tap(find.byType(AppToggle).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
      expect(_toggle(tester, 0).value, isFalse);
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
    });

    testWidgets('two quick toggles both end up saved', (tester) async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeSave = (call, _) => gates[call - 1].future;
      await DownloadsHarness.open(tester, downloads: downloads);

      await tester.tap(find.byType(AppToggle).at(0));
      await tester.tap(find.byType(AppToggle).at(1));
      await tester.pump();
      expect(_toggle(tester, 0).value, isFalse);
      expect(_toggle(tester, 1).value, isFalse);
      expect(downloads.saves, hasLength(1));

      gates[0].complete();
      await tester.pump();
      gates[1].complete();
      await tester.pumpAndSettle();
      expect(downloads.saves, hasLength(2));
      final saved = await downloads.fetchSettings();
      expect(saved.wifiOnly, isFalse);
      expect(saved.autoDownload, isFalse);
      expect(downloads.maxSavesInFlight, 1);
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('an older failure puts back only its own toggle', (
      tester,
    ) async {
      final gates = [Completer<void>(), Completer<void>()];
      final downloads = StubDownloads()
        ..beforeSave = (call, _) => gates[call - 1].future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.byType(AppToggle).at(0));
      await tester.tap(find.byType(AppToggle).at(1));
      await tester.pump();

      gates[0].completeError(stubFailure);
      await tester.pump();
      gates[1].complete();
      await tester.pumpAndSettle();
      expect(_toggle(tester, 0).value, isTrue, reason: 'its save failed');
      expect(_toggle(tester, 1).value, isFalse, reason: 'its save worked');
      final saved = await downloads.fetchSettings();
      expect(saved.wifiOnly, isTrue);
      expect(saved.autoDownload, isFalse);
      expect(find.byType(AppAlert), findsOneWidget);
    });

    testWidgets('leaving while a toggle is saved still saves it', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeSave = (_, _) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads);
      await tester.tap(find.byType(AppToggle).first);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await downloads.fetchSettings()).wifiOnly, isFalse);
    });

    testWidgets('semantics: the toggles are named and report their position', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await DownloadsHarness.open(tester, downloads: StubDownloads());
      await tester.tap(find.byType(AppToggle).last);
      await tester.pumpAndSettle();

      for (final (i, title, description, on) in [
        (0, 'Download on Wi-Fi only', 'Avoid using mobile data', true),
        (
          1,
          'Auto-download new reviewers',
          'Save new course materials automatically',
          false,
        ),
      ]) {
        final node = tester.getSemantics(
          find
              .descendant(
                of: find.byType(AppToggleRow).at(i),
                matching: find.byType(AppTapTarget),
              )
              .first,
        );
        final data = node.getSemanticsData();
        expect(data.label, contains(title), reason: 'toggle $i');
        expect(data.label, contains(description), reason: 'toggle $i');
        expect(
          data.flagsCollection.isToggled,
          on ? Tristate.isTrue : Tristate.isFalse,
          reason: 'toggle $i',
        );
        expect(
          data.hasAction(SemanticsAction.tap),
          isTrue,
          reason: 'toggle $i',
        );
      }
      handle.dispose();
    });

    testWidgets(
      'semantics: a pack is a button named by its title and contents',
      (tester) async {
        final handle = tester.ensureSemantics();
        await DownloadsHarness.open(tester, downloads: StubDownloads());
        final data = tester.getSemantics(_card(firstPackId)).getSemanticsData();
        expect(
          data.label,
          '${packTitles.first}, Reviewers + 3 quizzes · 48 MB',
        );
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        // The texts inside do not read a second time.
        expect(find.bySemanticsLabel(RegExp('ITE 13')), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('semantics: the storage bar says how much is used', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await DownloadsHarness.open(tester, downloads: StubDownloads());
      final node = tester.getSemantics(find.bySemanticsLabel('Storage used'));
      final data = node.getSemanticsData();
      expect(data.label, 'Storage used');
      expect(data.value, '120 MB of 500 MB used');
      expect(find.bySemanticsLabel('Storage used'), findsOneWidget);
      handle.dispose();
    });
  });

  group('DownloadsScreen: states', () {
    testWidgets('loading shows the loader under the back bar', (tester) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeFetchPacks = (_) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      expect(find.text('Downloads'), findsOneWidget);
      expect(find.byType(DownloadsStorageCard), findsNothing, reason: 'waits');
      expect(_cards, findsNothing);
      expect(find.byType(AppToggleRow), findsNothing);
      expect(find.byType(DownloadsNote), findsNothing);
      // The loader sits under the bar, in the middle of the page.
      final loader = tester.getCenter(find.byType(AppLoader));
      expect(loader.dx, 428 / 2);
      expect(loader.dy, greaterThan(48));

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(_listed(tester), hasLength(3));
      expect(find.byType(DownloadsStorageCard), findsOneWidget);
    });

    testWidgets('the page waits for the storage as well', (tester) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()
        ..beforeFetchStorage = (_) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_cards, findsNothing, reason: 'the packs are in, but wait');

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(DownloadsStorageCard), findsOneWidget);
      expect(_listed(tester), hasLength(3));
    });

    testWidgets('slow settings show a small loader where the rows go', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()
        ..beforeFetchSettings = (_) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_listed(tester), hasLength(3));
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(AppToggleRow), findsNothing);
      expect(find.byKey(const ValueKey('downloads-divider')), findsOneWidget);
      expect(find.byType(DownloadsNote), findsOneWidget);
      final before = tester.getTopLeft(find.byType(DownloadsNote));

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.byType(DownloadsNote)),
        before,
        reason: 'the note does not jump',
      );
    });

    testWidgets('only the storage failing leaves its card out', (tester) async {
      final downloads = StubDownloads()
        ..beforeFetchStorage = (_) async => throw stubFailure;
      await DownloadsHarness.open(tester, downloads: downloads);
      expect(find.byType(DownloadsStorageCard), findsNothing);
      expect(find.text('Storage used'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('Downloaded packs'), findsOneWidget);
      expect(_listed(tester), hasLength(3));
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(find.byType(DownloadsNote), findsOneWidget);
      // The heading takes the card's place under the bar.
      expect(tester.getTopLeft(find.byType(SectionHeader)).dy, 48 + 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only the settings failing shows a retry where the rows go', (
      tester,
    ) async {
      final downloads = StubDownloads()..beforeFetchSettings = failFirst(1);
      await DownloadsHarness.open(tester, downloads: downloads);
      expect(find.byType(DownloadsStorageCard), findsOneWidget);
      expect(_listed(tester), hasLength(3));
      expect(find.byType(AppToggleRow), findsNothing);
      expect(find.byType(AppToggle), findsNothing);
      expect(find.byKey(const ValueKey('downloads-divider')), findsOneWidget);
      expect(find.byType(DownloadsNote), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(DownloadsScreen.settingsErrorTitle), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(_toggle(tester, 0).value, isTrue);
      expect(downloads.settingsCalls, 2);
      expect(downloads.packsCalls, 1, reason: 'only the settings load again');
      expect(downloads.storageCalls, 1);
    });

    testWidgets('empty shows a line where the packs would be', (tester) async {
      final h = await DownloadsHarness.open(tester, config: emptyConfig);
      expect(_cards, findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No downloads yet'), findsOneWidget);
      expect(
        find.text('Packs you download will be listed here.'),
        findsOneWidget,
      );
      // Everything else stays.
      expect(find.text('Storage used'), findsOneWidget);
      expect(find.text('0 B / 500 MB'), findsOneWidget);
      expect(find.text('Downloaded packs'), findsOneWidget);
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(find.byType(DownloadsNote), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        0,
      );

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(h.location, '/');
    });

    testWidgets('error shows the error state under the back bar', (
      tester,
    ) async {
      final h = await DownloadsHarness.open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.byType(DownloadsStorageCard), findsNothing);
      expect(_cards, findsNothing);
      expect(find.byType(AppToggleRow), findsNothing);
      expect(find.byType(DownloadsNote), findsNothing);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(h.location, '/');
    });

    testWidgets('Try again reloads the packs, the storage and the settings', (
      tester,
    ) async {
      final downloads = StubDownloads()..beforeFetchPacks = failFirst(1);
      await DownloadsHarness.open(tester, downloads: downloads);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(AppToggleRow), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(_listed(tester), hasLength(3));
      expect(find.byType(DownloadsStorageCard), findsOneWidget);
      expect(find.byType(AppToggleRow), findsNWidgets(2));
      expect(downloads.packsCalls, 2);
      expect(downloads.storageCalls, 2);
      expect(downloads.settingsCalls, 2);
    });

    testWidgets('a failed reload after a removal shows the error state', (
      tester,
    ) async {
      final downloads = StubDownloads();
      await DownloadsHarness.open(tester, downloads: downloads);
      downloads.beforeFetchPacks = failFirst(1000);
      await _startRemoving(tester, firstPackId);
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);

      downloads.beforeFetchPacks = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(_listed(tester), [secondPackId, thirdPackId]);
    });
  });

  group('DownloadsScreen: navigation', () {
    testWidgets('back pops to the page underneath', (tester) async {
      final h = await DownloadsHarness.open(tester);
      expect(h.location, Routes.downloads);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(h.location, '/');
      expect(find.text('start'), findsOneWidget);
      expect(find.byType(DownloadsScreen), findsNothing);
    });

    testWidgets('back goes to My Materials when nothing is underneath', (
      tester,
    ) async {
      final h = await DownloadsHarness.open(tester, deepLink: true);
      expect(find.byType(DownloadsScreen), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(h.location, Routes.study);
      expect(find.text('study'), findsOneWidget);
    });

    testWidgets('leaving while the page loads does not throw', (tester) async {
      final gate = Completer<void>();
      final downloads = StubDownloads();
      downloads.beforeFetchPacks = (_) => gate.future;
      downloads.beforeFetchSettings = (_) => gate.future;
      await DownloadsHarness.open(tester, downloads: downloads, settle: false);
      expect(find.byType(AppLoader), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(DownloadsScreen), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('DownloadsScreen: layout', () {
    for (final size in const [Size(428, 870), Size(360, 800), Size(360, 640)]) {
      testWidgets('fits at ${size.width.round()}x${size.height.round()}', (
        tester,
      ) async {
        await DownloadsHarness.open(tester, size: size);
        expect(tester.takeException(), isNull);
        for (final text in [
          'Storage used',
          '120 MB / 500 MB',
          'Downloaded packs',
          'Download on Wi-Fi only',
          'Auto-download new reviewers',
          'Save new course materials automatically',
        ]) {
          expect(_cut(tester, text), isFalse, reason: text);
        }
        // Nothing is wider than the page.
        for (final card in [
          find.byType(DownloadsStorageCard),
          ...[for (var i = 0; i < 3; i++) _cards.at(i)],
          find.byType(DownloadsNote),
        ]) {
          final rect = tester.getRect(card);
          expect(rect.left, 16);
          expect(rect.right, size.width - 16);
        }
      });
    }

    testWidgets('fits at 360 with larger text', (tester) async {
      await DownloadsHarness.open(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      for (final text in [
        'Storage used',
        '120 MB / 500 MB',
        'Downloaded packs',
        'Download on Wi-Fi only',
      ]) {
        expect(_cut(tester, text), isFalse, reason: text);
      }
      // The page scrolls to the note.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(find.text(DownloadsNote.text), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits at 428 with larger text', (tester) async {
      await DownloadsHarness.open(tester, textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(_cut(tester, 'Storage used'), isFalse);
    });

    testWidgets('a pack name that does not fit wraps to a second line', (
      tester,
    ) async {
      await DownloadsHarness.open(tester, size: const Size(360, 800));
      // "CSC126 · Midterm pack" is 200 wide and the title has 188 here.
      expect(_cut(tester, 'CSC126 · Midterm pack'), isFalse);
      expect(tester.getSize(_cards.at(1)).height, greaterThan(80));
      expect(tester.getSize(_cards.at(1)).height, 80 + 28);
      expect(tester.getSize(_cards.at(0)).height, 80, reason: 'one line fits');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a very long pack name stops at two lines with an ellipsis', (
      tester,
    ) async {
      const long =
          'ITE 13 · Weeks 1 to 4 · Data Structures and Algorithms, the full '
          'review pack for the midterm and the finals of the second semester';
      const meta =
          '12 reviewers + 8 quizzes + 5 flashcard sets and a mind map for '
          'every week of the term';
      await DownloadsHarness.open(
        tester,
        size: const Size(360, 640),
        overrides: [
          studyPacksProvider.overrideWith(
            (ref) async => [_pack('long', long, contents: meta)],
          ),
        ],
      );
      expect(tester.takeException(), isNull);
      expect(_cut(tester, long), isTrue, reason: 'two lines, then cut');
      expect(
        tester.getSize(find.text(long)).height,
        2 * 28,
        reason: 'the title takes two lines at most',
      );
      expect(_cut(tester, '$meta · 5 MB'), isTrue);
      final card = tester.getRect(_cards.first);
      expect(card.left, 16);
      expect(card.right, 360 - 16);
      // The chevron is still inside the card.
      expect(
        tester
            .getRect(
              find.byIcon(tester.widget<Icon>(find.byType(Icon).first).icon!),
            )
            .right,
        lessThanOrEqualTo(card.right),
      );
    });

    testWidgets('the last part clears the system navigation bar', (
      tester,
    ) async {
      await DownloadsHarness.open(
        tester,
        size: const Size(360, 640),
        bottomInset: 24,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      final note = tester.getRect(find.byType(DownloadsNote));
      // The page's 16 and the bar's 24 below the note.
      expect(note.bottom, 640 - 16 - 24);
    });

    testWidgets('a short page needs no scrolling', (tester) async {
      await DownloadsHarness.open(tester, size: const Size(428, 870));
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scroll.position.maxScrollExtent, 0);
    });

    for (final (name, config) in [
      ('error', errorConfig),
      ('empty', emptyConfig),
    ]) {
      testWidgets('the $name state fits at 360 with larger text', (
        tester,
      ) async {
        await DownloadsHarness.open(
          tester,
          size: const Size(360, 640),
          textScale: 1.3,
          config: config,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byType(config == errorConfig ? ErrorState : EmptyState),
          findsOneWidget,
        );
      });
    }

    testWidgets('the notices fit at 360 with larger text', (tester) async {
      final downloads = StubDownloads();
      downloads.beforeSave = (_, _) async => throw stubFailure;
      downloads.beforeRemove = (_, _) async => throw stubFailure;
      await DownloadsHarness.open(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        downloads: downloads,
      );

      // The failed save: under the rows.
      await tester.ensureVisible(find.byType(AppToggle).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppToggle).first);
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The failed removal: in the sheet, with both buttons still in reach.
      await tester.ensureVisible(_card(firstPackId));
      await tester.pumpAndSettle();
      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove download'));
      await tester.pumpAndSettle();
      expect(_inSheet(find.byType(AppAlert)), findsOneWidget);
      expect(tester.takeException(), isNull);
      final screen = tester.getRect(find.byType(MaterialApp));
      expect(
        tester.getRect(find.widgetWithText(AppButton, 'Keep')).bottom,
        lessThanOrEqualTo(screen.bottom),
      );
    });
  });

  group('in the app', () {
    testWidgets('My Materials opens Downloads; removing a pack shows on both', (
      tester,
    ) async {
      final downloads = StubDownloads();
      await app.pumpStudy(
        tester,
        overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
      );
      expect(app.richLine('3 items saved · 120 MB'), findsOneWidget);

      await tester.tap(find.text('Manage downloads'));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.downloads);
      expect(find.byType(DownloadsScreen), findsOneWidget);
      expect(_listed(tester), [firstPackId, secondPackId, thirdPackId]);

      await tester.tap(_card(firstPackId));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove download'));
      await tester.pumpAndSettle();
      expect(_listed(tester), [secondPackId, thirdPackId]);
      expect(find.text('72 MB / 500 MB'), findsOneWidget);

      // Back on My Materials, the offline card is right.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.study);
      expect(find.byType(DownloadsScreen), findsNothing);
      expect(app.richLine('2 items saved · 72 MB'), findsOneWidget);
      expect(find.text(packTitles.first), findsNothing);
      expect(find.text(packTitles[1]), findsOneWidget);
    });

    testWidgets('a removal that ends after leaving is right on My Materials', (
      tester,
    ) async {
      final gate = Completer<void>();
      final downloads = StubDownloads()..beforeRemove = (_, _) => gate.future;
      await app.pumpStudy(
        tester,
        overrides: [downloadRepositoryProvider.overrideWithValue(downloads)],
      );
      await tester.tap(find.text('Manage downloads'));
      await tester.pumpAndSettle();
      await _startRemoving(tester, firstPackId);
      await _tapScrim(tester);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.study);
      expect(app.richLine('3 items saved · 120 MB'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(app.richLine('2 items saved · 72 MB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('its route shows the screen, and back goes to My Materials', (
      tester,
    ) async {
      await app.pumpStudy(tester, location: Routes.downloads);
      expect(find.byType(DownloadsScreen), findsOneWidget);
      expect(find.text('Storage used'), findsOneWidget);
      expect(_listed(tester), hasLength(3));
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(app.location(tester), Routes.study);
    });
  });
}
