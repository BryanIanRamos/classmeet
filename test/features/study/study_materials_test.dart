import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/section_header.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/navigation/app_tabs.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_material_repository.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/offline_pack.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/presentation/widgets/profile_header.dart';
import 'package:classmeet/features/study/application/study_materials_providers.dart';
import 'package:classmeet/features/study/presentation/screens/all_materials_screen.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
import 'package:classmeet/features/study/presentation/screens/study_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_materials_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_quizzes_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_format.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_hero_card.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_in_progress_card.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_offline_card.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_recent_row.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_tab.dart';
import 'package:classmeet/features/study/presentation/widgets/materials_tool_tiles.dart';
import 'package:classmeet/features/study/presentation/widgets/my_classes_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'study_test_helpers.dart';

/// A section header by its title.
Finder section(String title) =>
    find.byWidgetPredicate((w) => w is SectionHeader && w.title == title);

/// The "View all" link of the section [title].
Finder viewAll(String title) =>
    find.descendant(of: section(title), matching: find.text('View all'));

Finder tile(MaterialKind kind) =>
    find.byWidgetPredicate((w) => w is MaterialsToolTile && w.kind == kind);

/// A tab of the bar, by its label ("My Classes" may also title its body).
Finder tab(String label) =>
    find.descendant(of: find.byType(AppTabs), matching: find.text(label));

StudyMaterial material(String id, MaterialKind kind, {String? title}) =>
    StudyMaterial(
      id: id,
      title: title ?? 'Title of $id',
      kind: kind,
      source: MaterialSource.text,
      createdAt: evening,
    );

Future<List<StudyMaterial>> libraryOf(WidgetTester tester) =>
    container(tester).read(studyLibraryProvider.future);

/// The fake library with a gate, a failure and a call counter in front of
/// `fetchMaterials`, to look at the loading, error and reload behaviour.
final class _ProbeMaterials implements MaterialRepository {
  _ProbeMaterials({this.gate, this.failFirst = 0})
    : _inner = FakeMaterialRepository(FakeConfig.instant, clock: () => evening);

  final MaterialRepository _inner;

  /// `fetchMaterials` waits for it.
  final Completer<void>? gate;

  /// How many of the first calls to `fetchMaterials` fail.
  int failFirst;

  /// How many times `fetchMaterials` was called.
  int libraryCalls = 0;

  @override
  Future<List<StudyMaterial>> fetchMaterials({
    String? classId,
    MaterialKind? kind,
  }) async {
    libraryCalls++;
    await gate?.future;
    if (failFirst > 0) {
      failFirst--;
      throw const RepositoryException('library failed (probe)');
    }
    return _inner.fetchMaterials(classId: classId, kind: kind);
  }

  @override
  Future<List<StudyMaterial>> fetchInProgress() => _inner.fetchInProgress();

  @override
  Future<List<StudyMaterial>> fetchRecent() => _inner.fetchRecent();

  @override
  Future<StudyMaterial> fetchMaterial(String materialId) =>
      _inner.fetchMaterial(materialId);

  @override
  Stream<UploadItem> upload(String fileName, int totalBytes) =>
      _inner.upload(fileName, totalBytes);

  @override
  Future<StudyMaterial> saveWrittenReviewer(
    ReviewerDraft draft, {
    String? materialId,
  }) => _inner.saveWrittenReviewer(draft, materialId: materialId);

  @override
  Future<StudyMaterial> createReviewer({
    required String classId,
    required String title,
    required List<UploadItem> uploads,
  }) => _inner.createReviewer(classId: classId, title: title, uploads: uploads);
}

void main() {
  // Real type, so the designed sizes and wraps are the shipped ones.
  setUpAll(loadAppFonts);

  group('the Study screen', () {
    testWidgets('shows the header and the tab bar over My Materials', (
      tester,
    ) async {
      await pumpStudy(tester);
      expect(find.byType(StudyScreen), findsOneWidget);

      // Header: username greeting (D-19) and program · school.
      expect(find.text('Good evening, Bryan!'), findsOneWidget);
      expect(find.text('BSIT 2A · CSU'), findsOneWidget);

      // The underline tab bar, My Materials selected.
      final tabs = tester.widget<AppTabs>(find.byType(AppTabs));
      expect(tabs.style, AppTabsStyle.underline);
      expect(tabs.selectedIndex, 0);
      expect(
        [for (final t in tabs.tabs) t.label],
        ['My Materials', 'My Classes'],
      );
      expect(find.byType(MyClassesTab), findsNothing);
    });

    testWidgets('the header search icon opens Search (GAP-28)', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.search);
    });

    testWidgets('a tab tap moves the URL and swaps the body', (tester) async {
      await pumpStudy(tester);
      expect(location(tester), Routes.study);

      await tester.tap(tab('My Classes'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyClasses);
      expect(find.byType(MyClassesTab), findsOneWidget);
      expect(find.byType(MaterialsHeroCard), findsNothing);
      expect(
        tester.widget<AppTabs>(find.byType(AppTabs)).selectedIndex,
        1,
        reason: 'the bar follows the URL',
      );

      await tester.tap(tab('My Materials'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
      expect(find.byType(MyClassesTab), findsNothing);
      expect(find.byType(MaterialsHeroCard), findsOneWidget);
      expect(tester.widget<AppTabs>(find.byType(AppTabs)).selectedIndex, 0);
    });

    testWidgets('?tab=classes opens My Classes, anything else My Materials', (
      tester,
    ) async {
      await pumpStudy(tester, location: Routes.studyClasses);
      expect(find.byType(MyClassesTab), findsOneWidget);
      expect(
        tester.widget<StudyScreen>(find.byType(StudyScreen)).tab,
        'classes',
      );
      expect(tester.widget<AppTabs>(find.byType(AppTabs)).selectedIndex, 1);

      router(tester).go('/study?tab=nonsense');
      await tester.pumpAndSettle();
      expect(find.byType(MyClassesTab), findsNothing);
      expect(find.byType(MaterialsHeroCard), findsOneWidget);
      expect(tester.widget<AppTabs>(find.byType(AppTabs)).selectedIndex, 0);
    });
  });

  group('My Materials, default data', () {
    testWidgets(
      'shows the hero card, the tiles and the counts of the library',
      (tester) async {
        await pumpStudy(tester);

        expect(find.text('Create something new'), findsOneWidget);
        expect(find.text('Turn your notes into study tools.'), findsOneWidget);
        expect(find.text('Create material'), findsOneWidget);

        expect(find.text('Browse by tool'), findsOneWidget);
        final library = await libraryOf(tester);
        expect(library, isNotEmpty);
        var total = 0;
        for (final kind in MaterialKind.values) {
          final count = library.where((m) => m.kind == kind).length;
          total += count;
          expect(count, greaterThan(0), reason: '${kind.label} has samples');
          final shown = tile(kind);
          expect(shown, findsOneWidget);
          expect(
            find.descendant(of: shown, matching: find.text(kind.label)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: shown,
              matching: find.text(toolCountLabel(kind, count)),
            ),
            findsOneWidget,
          );
        }
        expect(total, library.length, reason: 'every item is in one tile');
        // The tile order of the design.
        expect(
          [
            for (final t in tester.widgetList<MaterialsToolTile>(
              find.byType(MaterialsToolTile),
            ))
              t.kind,
          ],
          [
            MaterialKind.reviewer,
            MaterialKind.quiz,
            MaterialKind.flashcards,
            MaterialKind.mindMap,
          ],
        );
        expect(
          find.descendant(
            of: tile(MaterialKind.flashcards),
            matching: find.byIcon(AppIcons.layers),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows In Progress with its bar, meta line and chevron', (
      tester,
    ) async {
      await pumpStudy(tester);
      expect(find.text('In Progress'), findsOneWidget);
      final card = find.byType(MaterialsInProgressCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('Data Structure Reviewer'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('40%')),
        findsOneWidget,
      );
      expect(richLine('1 module left · 40% read'), findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.byIcon(AppIcons.fileText)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.byIcon(AppIcons.chevronRight)),
        findsOneWidget,
      );
    });

    testWidgets('shows Recently Created relative to the clock', (tester) async {
      await pumpStudy(tester);
      expect(find.text('Recently Created'), findsOneWidget);
      expect(find.byType(MaterialsRecentRow), findsNWidgets(2));
      // Newest first; the clock is Tuesday 2026-11-24 evening.
      expect(find.text('Networking Quiz Reviewer'), findsOneWidget);
      expect(find.text('Created today'), findsOneWidget);
      expect(find.text('OSI Model Mind Map'), findsOneWidget);
      expect(find.text('Created yesterday'), findsOneWidget);
      // A document for the quiz reviewer, a network for the mind map.
      expect(
        find.descendant(
          of: find.byType(MaterialsRecentRow).first,
          matching: find.byIcon(AppIcons.fileText),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(MaterialsRecentRow).last,
          matching: find.byIcon(AppIcons.network),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows Downloaded for offline: the header and two packs', (
      tester,
    ) async {
      await pumpStudy(tester);
      final packs = await container(
        tester,
      ).read(downloadRepositoryProvider).fetchPacks();
      final usage = await container(
        tester,
      ).read(downloadRepositoryProvider).fetchStorageUsage();
      expect(packs.length, greaterThan(2), reason: 'the card lists only two');

      expect(find.text('Downloaded for offline'), findsOneWidget);
      expect(viewAll('Downloaded for offline'), findsOneWidget);
      expect(find.text('Ready to study anywhere'), findsOneWidget);
      expect(
        richLine('${packs.length} items saved · ${sizeLabel(usage.usedBytes)}'),
        findsOneWidget,
      );
      for (final pack in packs.take(2)) {
        expect(find.text(pack.title), findsOneWidget);
        expect(
          richLine('${pack.contentsLabel} · ${sizeLabel(pack.sizeBytes)}'),
          findsOneWidget,
        );
      }
      expect(find.text(packs[2].title), findsNothing);
      expect(find.text('Manage downloads'), findsOneWidget);
      expect(find.byIcon(AppIcons.wifiOff), findsOneWidget);
      expect(find.byIcon(AppIcons.circleCheck), findsNWidgets(2));
    });

    testWidgets('a pack of one reads "1 item saved"', (tester) async {
      await pumpStudy(
        tester,
        overrides: [
          studyPacksProvider.overrideWith(
            (ref) async => const [
              OfflinePack(
                id: 'only',
                title: 'ITE16 · Finals pack',
                contentsLabel: '1 reviewer',
                sizeBytes: 1572864,
              ),
            ],
          ),
        ],
      );
      expect(richLine('1 item saved · 120 MB'), findsOneWidget);
      expect(richLine('1 reviewer · 1.5 MB'), findsOneWidget);
      expect(find.byIcon(AppIcons.circleCheck), findsOneWidget);
    });

    testWidgets('lists at most three In Progress and Recently Created cards', (
      tester,
    ) async {
      final many = [
        for (var i = 1; i <= 5; i++) material('m$i', MaterialKind.reviewer),
      ];
      await pumpStudy(
        tester,
        overrides: [
          studyInProgressProvider.overrideWith(
            (ref) async => [
              for (final m in many) m.copyWith(modulesLeft: 2, readTotal: 4),
            ],
          ),
          studyRecentProvider.overrideWith((ref) async => many),
        ],
      );
      expect(find.byType(MaterialsInProgressCard), findsNWidgets(3));
      expect(find.byType(MaterialsRecentRow), findsNWidgets(3));
      expect(find.text('Title of m3'), findsNWidgets(2));
      expect(find.text('Title of m4'), findsNothing);
      expect(richLine('2 modules left · 0% read'), findsNWidgets(3));
    });
  });

  group('My Materials, empty and error scenarios', () {
    testWidgets('empty: the hero and the tiles stay, the sections hide', (
      tester,
    ) async {
      await pumpStudy(tester, config: emptyConfig);
      expect(find.text('Create something new'), findsOneWidget);
      expect(find.text('Browse by tool'), findsOneWidget);
      for (final kind in MaterialKind.values) {
        expect(find.text(toolCountLabel(kind, 0)), findsOneWidget);
      }
      expect(find.text('0 reviewers'), findsOneWidget);
      expect(find.text('0 quizzes'), findsOneWidget);
      expect(find.text('0 sets'), findsOneWidget);
      expect(find.text('0 maps'), findsOneWidget);

      expect(find.text('In Progress'), findsNothing);
      expect(find.text('Recently Created'), findsNothing);
      expect(find.text('Downloaded for offline'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty: the tiles still open the tools', (tester) async {
      await pumpStudy(tester, config: emptyConfig);
      await tester.tap(tile(MaterialKind.flashcards));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyTool('flashcards'));
    });

    testWidgets('error: a retryable error state replaces the page', (
      tester,
    ) async {
      await pumpStudy(tester, config: errorConfig);
      // The header has no name without a profile.
      expect(find.text('Good evening!'), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Create something new'), findsNothing);
      expect(find.byType(MaterialsToolTile), findsNothing);
      // The tab bar stays, so the user can leave.
      expect(find.byType(AppTabs), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error: retry loads the page when the next try works', (
      tester,
    ) async {
      final probe = _ProbeMaterials(failFirst: 1);
      await pumpStudy(
        tester,
        overrides: [materialRepositoryProvider.overrideWithValue(probe)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(probe.libraryCalls, 1);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(probe.libraryCalls, 2);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Create something new'), findsOneWidget);
      expect(find.text('Data Structure Reviewer'), findsOneWidget);
    });

    testWidgets('loading: a loader shows until the library arrives', (
      tester,
    ) async {
      final gate = Completer<void>();
      final probe = _ProbeMaterials(gate: gate);
      await pumpStudy(
        tester,
        overrides: [materialRepositoryProvider.overrideWithValue(probe)],
        settle: false,
      );
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byType(MaterialsHeroCard), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(AppTabs), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.byType(MaterialsHeroCard), findsOneWidget);
    });

    testWidgets('a failing section hides alone; the others stay', (
      tester,
    ) async {
      await pumpStudy(
        tester,
        overrides: [
          studyRecentProvider.overrideWith(
            (ref) => Future<List<StudyMaterial>>.error(
              const RepositoryException('recent failed'),
            ),
          ),
          studyPacksProvider.overrideWith(
            (ref) => Future<List<OfflinePack>>.error(
              const RepositoryException('packs failed'),
            ),
          ),
        ],
      );
      expect(find.text('Recently Created'), findsNothing);
      expect(find.text('Downloaded for offline'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Create something new'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('without the storage size the header counts the packs only', (
      tester,
    ) async {
      await pumpStudy(
        tester,
        overrides: [
          studyStorageProvider.overrideWith(
            (ref) => Future<StorageUsage>.error(
              const RepositoryException('storage failed'),
            ),
          ),
        ],
      );
      expect(richLine('3 items saved'), findsOneWidget);
      expect(find.text('Ready to study anywhere'), findsOneWidget);
    });
  });

  group('My Materials, navigation', () {
    testWidgets('+ Create material opens Create', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.text('Create material'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.create);
    });

    for (final kind in MaterialKind.values) {
      testWidgets('the ${kind.label} tile opens its tool', (tester) async {
        await pumpStudy(tester);
        await tester.tap(tile(kind));
        await tester.pumpAndSettle();
        expect(location(tester), Routes.studyTool(kind.name));
        // Quizzes is CS5, reviewers CS4, mind maps CS8 and flashcards CS6
        // (the first deck).
        expect(
          find.byType(YourQuizzesScreen),
          kind == MaterialKind.quiz ? findsOneWidget : findsNothing,
        );
        final page = MaterialToolPage.ofTool(kind.name);
        expect(
          find.byWidgetPredicate(
            (w) => w is YourMaterialsScreen && w.page == page,
          ),
          page == null ? findsNothing : findsOneWidget,
        );
        expect(
          find.byType(FlashcardsScreen),
          kind == MaterialKind.flashcards ? findsOneWidget : findsNothing,
        );
        expect(find.byType(ComingSoonScreen), findsNothing);
      });
    }

    testWidgets('Browse by tool "View all" opens all the tools', (
      tester,
    ) async {
      await pumpStudy(tester);
      await tester.tap(viewAll('Browse by tool'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyTool('all'));
      expect(find.byType(AllMaterialsScreen), findsOneWidget);
    });

    testWidgets('an In Progress card opens its reviewer in the reader', (
      tester,
    ) async {
      await pumpStudy(tester);
      await tester.tap(find.text('Data Structure Reviewer'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('data-structure-reviewer'));
    });

    testWidgets('the chevron of an In Progress card opens it too', (
      tester,
    ) async {
      await pumpStudy(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(MaterialsInProgressCard),
          matching: find.byIcon(AppIcons.chevronRight),
        ),
      );
      await tester.pumpAndSettle();
      expect(location(tester), Routes.reader('data-structure-reviewer'));
    });

    // Reviewers open the reader, mind maps the mind map view (CS9); quizzes
    // open "Your quizzes" (CS5); flashcards open their deck (CS6).
    for (final (kind, id, expected) in <(MaterialKind, String, String)>[
      (MaterialKind.reviewer, 'week-1', Routes.reader('week-1')),
      (
        MaterialKind.mindMap,
        'osi-model-mind-map',
        Routes.mindMap('osi-model-mind-map'),
      ),
      (MaterialKind.quiz, 'q-1', Routes.studyTool('quiz')),
      (MaterialKind.flashcards, 'f-1', Routes.flashcards('f-1')),
    ]) {
      testWidgets('a recent ${kind.name} opens $expected', (tester) async {
        await pumpStudy(
          tester,
          overrides: [
            studyRecentProvider.overrideWith(
              (ref) async => [material(id, kind)],
            ),
          ],
        );
        await tester.tap(find.text('Title of $id'));
        await tester.pumpAndSettle();
        expect(location(tester), expected);
      });
    }

    testWidgets('the sample recents open the study tools and the reader', (
      tester,
    ) async {
      // "Networking Quiz Reviewer" is a quiz in the data; "OSI Model Mind Map"
      // a mind map.
      await pumpStudy(tester);
      await tester.tap(find.text('Networking Quiz Reviewer'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyTool('quiz'));

      router(tester).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('OSI Model Mind Map'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mindMap('osi-model-mind-map'));
    });

    testWidgets('the offline header opens Downloads', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.text('Ready to study anywhere'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.downloads);
    });

    testWidgets('the offline chevron opens Downloads', (tester) async {
      await pumpStudy(tester);
      await tester.tap(
        find
            .descendant(
              of: find.byType(MaterialsOfflineCard),
              matching: find.byIcon(AppIcons.chevronRight),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(location(tester), Routes.downloads);
    });

    testWidgets('the offline "View all" opens Downloads', (tester) async {
      await pumpStudy(tester);
      await tester.tap(viewAll('Downloaded for offline'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.downloads);
    });

    testWidgets('"Manage downloads" opens Downloads', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.text('Manage downloads'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.downloads);
    });

    testWidgets('a pack row is not a button', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.text('ITE 13 · Weeks 1 to 4'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('the header avatar and bell still work', (tester) async {
      await pumpStudy(tester);
      await tester.tap(find.bySemanticsLabel('Notifications'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.notifications);
    });
  });

  group('My Materials, reloading', () {
    testWidgets('pull to refresh reloads the library', (tester) async {
      final probe = _ProbeMaterials();
      await pumpStudy(
        tester,
        size: const Size(428, 926),
        overrides: [materialRepositoryProvider.overrideWithValue(probe)],
      );
      expect(probe.libraryCalls, 1);

      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(probe.libraryCalls, 2);
      expect(find.text('Create something new'), findsOneWidget);
      expect(find.text('Data Structure Reviewer'), findsOneWidget);
    });

    testWidgets('pull to refresh works on the empty page too', (tester) async {
      await pumpStudy(tester, config: emptyConfig, size: const Size(428, 926));
      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Create something new'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('coming back from a screen reloads the page', (tester) async {
      final probe = _ProbeMaterials();
      await pumpStudy(
        tester,
        overrides: [materialRepositoryProvider.overrideWithValue(probe)],
      );
      expect(probe.libraryCalls, 1);

      await tester.tap(find.text('Manage downloads'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.downloads);
      expect(probe.libraryCalls, 1, reason: 'nothing reloads while away');

      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
      expect(probe.libraryCalls, 2);
      // The old content stayed on screen meanwhile and is back, current.
      expect(find.text('Create something new'), findsOneWidget);
      expect(find.text('Data Structure Reviewer'), findsOneWidget);
    });

    test('invalidateStudyMaterials reloads all five providers', () async {
      var loads = 0;
      Future<List<T>> counted<T>() async {
        loads++;
        return <T>[];
      }

      final container = ProviderContainer(
        overrides: [
          studyLibraryProvider.overrideWith((ref) => counted<StudyMaterial>()),
          studyInProgressProvider.overrideWith(
            (ref) => counted<StudyMaterial>(),
          ),
          studyRecentProvider.overrideWith((ref) => counted<StudyMaterial>()),
          studyPacksProvider.overrideWith((ref) => counted<OfflinePack>()),
          studyStorageProvider.overrideWith((ref) async {
            loads++;
            return const StorageUsage(usedBytes: 0, totalBytes: 1);
          }),
        ],
      );
      addTearDown(container.dispose);
      Future<void> readAll() async {
        await container.read(studyLibraryProvider.future);
        await container.read(studyInProgressProvider.future);
        await container.read(studyRecentProvider.future);
        await container.read(studyPacksProvider.future);
        await container.read(studyStorageProvider.future);
      }

      await readAll();
      expect(loads, 5);
      invalidateStudyMaterials(container.invalidate);
      await readAll();
      expect(loads, 10);
    });
  });

  group('My Materials, layout', () {
    testWidgets('sizes, gaps and offsets are the designed ones', (
      tester,
    ) async {
      await pumpStudy(tester);
      Size sizeOf(Finder f) => tester.getSize(f);
      double top(Finder f) => tester.getTopLeft(f).dy;
      double bottom(Finder f) => tester.getBottomLeft(f).dy;
      double left(Finder f) => tester.getTopLeft(f).dx;

      // The tab bar: 48 high with 8 above it (spec 92, "Navbar Top").
      final tabs = find.byType(AppTabs);
      expect(sizeOf(tabs), const Size(428, 48));
      expect(top(tabs) - bottom(find.byType(ProfileHeader)), 8);

      final hero = find.byType(MaterialsHeroCard);
      final browse = section('Browse by tool');
      final tiles = find.byType(MaterialsToolTiles);
      final progressHeader = section('In Progress');
      final progress = find.byType(MaterialsInProgressCard);
      final recentHeader = section('Recently Created');
      final recent = find.byType(MaterialsRecentRow);
      final offlineHeader = section('Downloaded for offline');
      final offline = find.byType(MaterialsOfflineCard);

      // The 428 frame less the 12 beside the cards: Figma's 402 and 394 sit in
      // the frame's own 1 dp stroke.
      expect(sizeOf(hero), const Size(404, 130));
      expect(sizeOf(browse), const Size(396, 28));
      expect(sizeOf(tiles), const Size(396, 101));
      expect(sizeOf(find.byType(MaterialsToolTile).first), const Size(93, 101));
      expect(sizeOf(progressHeader).height, 28);
      expect(sizeOf(progress), const Size(404, 108));
      expect(sizeOf(recentHeader).height, 28);
      expect(sizeOf(recent.at(0)), const Size(404, 86));
      expect(sizeOf(recent.at(1)), const Size(404, 86));
      expect(sizeOf(offlineHeader), const Size(396, 28));
      expect(sizeOf(offline), const Size(396, 263));
      expect(left(hero), 12);
      expect(left(browse), 16);
      expect(left(tiles), 16);
      expect(left(progress), 12);
      expect(left(recent.at(0)), 12);
      expect(left(offline), 16);

      // 16 between the parts, and 16 under the tab bar and over the end.
      final parts = [
        hero,
        browse,
        tiles,
        progressHeader,
        progress,
        recentHeader,
        recent.at(0),
        recent.at(1),
        offlineHeader,
        offline,
      ];
      expect(top(hero) - bottom(tabs), 16);
      for (var i = 1; i < parts.length; i++) {
        expect(top(parts[i]) - bottom(parts[i - 1]), 16, reason: 'part $i');
      }
      // The whole page is the design's 1062 tall ("Frame 1147").
      expect(bottom(offline) + 16 - (top(hero) - 16), 1062);
    });

    testWidgets('inside the cards: the icons, texts and chevrons sit as drawn', (
      tester,
    ) async {
      await pumpStudy(tester);
      Offset inside(Finder child, Finder card) =>
          tester.getTopLeft(child) - tester.getTopLeft(card);

      // Hero: the copy block 16 in from the card's outer edge, the button 10
      // under the 48 tall title block, 176 wide.
      final hero = find.byType(MaterialsHeroCard);
      expect(
        inside(find.text('Create something new'), hero),
        const Offset(16, 16),
      );
      final button = find.ancestor(
        of: find.text('Create material'),
        matching: find.byType(TextButton),
      );
      expect(inside(button, hero), const Offset(16, 16 + 48 + 10));
      // 176 wide in Figma; the font's own measure of the label gives 175.9.
      expect(tester.getSize(button).width, closeTo(176, 0.5));
      expect(tester.getSize(button).height, 40);

      // A tile: icon 17 in, name 8 under it, count 5 under the name.
      final reviewers = tile(MaterialKind.reviewer);
      final icon = find.descendant(
        of: reviewers,
        matching: find.byIcon(AppIcons.bookOpen),
      );
      expect(inside(icon, reviewers), const Offset(17, 17));
      expect(inside(find.text('Reviewers'), reviewers).dy, 17 + 24 + 8);
      expect(inside(find.text('Reviewers'), reviewers).dx, 17);

      // In Progress: the 48 slot at the top left, the text 10 after it, the
      // bar 4 under the title, the chevron button centred and 16 from the text.
      final card = find.byType(MaterialsInProgressCard);
      expect(
        inside(
          find.descendant(of: card, matching: find.byIcon(AppIcons.fileText)),
          card,
        ),
        const Offset(17 + 12, 17 + 12),
      );
      final title = find.text('Data Structure Reviewer');
      expect(inside(title, card), const Offset(17 + 48 + 10, 17));
      final chevron = find.descendant(
        of: card,
        matching: find.byIcon(AppIcons.chevronRight),
      );
      expect(tester.getCenter(chevron).dy - tester.getTopLeft(card).dy, 54);
      expect(
        tester.getTopRight(card).dx - tester.getCenter(chevron).dx,
        17 + 20,
      );
      // (The 8 tall bar is centred beside its 14 tall percentage.)
      final bar = find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('progress-fill')),
      );
      expect(inside(bar, card).dy, 17 + 28 + 4 + 3);
      expect(tester.getSize(bar).height, 8);

      // A recent row: icon slot, title 10 after it, "Created today" under it.
      final row = find.byType(MaterialsRecentRow).first;
      expect(
        inside(find.text('Networking Quiz Reviewer'), row),
        const Offset(17 + 40 + 10, 17),
      );
      expect(inside(find.text('Created today'), row).dy, 17 + 28 + 4);

      // Offline card: padding 4 + border 1 + 16 to the header text, the
      // divider under 85, then the two 68 tall rows and the 32 tall link.
      final offline = find.byType(MaterialsOfflineCard);
      expect(
        inside(find.text('Ready to study anywhere'), offline).dy,
        1 + 4 + 16,
      );
      expect(
        inside(find.text('ITE 13 · Weeks 1 to 4'), offline).dy,
        1 + 4 + 85 + 8 + 4,
      );
      expect(
        inside(find.text('CSC126 · Midterm pack'), offline).dy,
        1 + 4 + 85 + 68 + 8 + 4,
      );
      expect(
        tester.getCenter(find.text('Manage downloads')).dy -
            tester.getTopLeft(offline).dy,
        closeTo(1 + 4 + 85 + 68 + 68 + 16, 0.5),
      );
    });

    for (final size in const [Size(360, 800), Size(428, 926)]) {
      testWidgets('nothing overflows at ${size.width.round()} dp', (
        tester,
      ) async {
        await pumpStudy(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(find.text('Create something new'), findsOneWidget);
        await reveal(tester, find.text('Manage downloads'));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the four tiles fit at 360 dp, in one row, without clipping', (
      tester,
    ) async {
      await pumpStudy(tester, size: const Size(360, 800));
      final tiles = find.byType(MaterialsToolTile);
      expect(tiles, findsNWidgets(4));
      final rects = [for (var i = 0; i < 4; i++) tester.getRect(tiles.at(i))];
      for (var i = 1; i < rects.length; i++) {
        expect(rects[i].top, rects[0].top, reason: 'one row');
        expect(rects[i].left - rects[i - 1].right, 8, reason: 'gap');
      }
      expect(rects.first.left, 16);
      expect(rects.last.right, 360 - 16);
      // Every name and count stays inside its tile and is shrunk by no more
      // than a tenth (the transformed corners give the drawn width).
      for (final kind in MaterialKind.values) {
        final shown = tile(kind);
        final box = tester.getRect(shown);
        for (final text in tester.widgetList<Text>(
          find.descendant(of: shown, matching: find.byType(Text)),
        )) {
          final line = find.descendant(
            of: shown,
            matching: find.text(text.data!),
          );
          final drawn =
              tester.getBottomRight(line).dx - tester.getTopLeft(line).dx;
          expect(drawn / tester.getSize(line).width, greaterThan(0.9));
          expect(
            tester.getBottomRight(line).dx,
            lessThanOrEqualTo(box.right),
            reason: text.data,
          );
        }
      }
    });

    // The tab alone: the greeting header above it is not made for larger text.
    testWidgets('large text at 360 dp shrinks the tiles, never overflows', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeConfigProvider.overrideWithValue(FakeConfig.instant),
            clockProvider.overrideWithValue(() => evening),
          ],
          retry: (_, _) => null,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const Scaffold(body: MaterialsTab()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MaterialsToolTile), findsNWidgets(4));
      await tester.scrollUntilVisible(
        find.text('Manage downloads'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('long titles ellipsize instead of overflowing', (tester) async {
      const long =
          'A very long reviewer title that goes on and on and on and on';
      await pumpStudy(
        tester,
        size: const Size(360, 1500),
        overrides: [
          studyInProgressProvider.overrideWith(
            (ref) async => [
              material(
                'long-1',
                MaterialKind.reviewer,
                title: long,
              ).copyWith(modulesLeft: 3, readDone: 1, readTotal: 4),
            ],
          ),
          studyRecentProvider.overrideWith(
            (ref) async => [material('long-2', MaterialKind.quiz, title: long)],
          ),
          studyPacksProvider.overrideWith(
            (ref) async => const [
              OfflinePack(
                id: 'long',
                title: long,
                contentsLabel: 'Reviewers, quizzes, flashcards and more',
                sizeBytes: 123456789,
              ),
            ],
          ),
        ],
      );
      expect(tester.takeException(), isNull);
      expect(find.text(long), findsNWidgets(3));
      expect(richLine('3 modules left · 25% read'), findsOneWidget);
    });
  });

  group('copy helpers', () {
    test('toolCountLabel is the tile wording of the design', () {
      expect(toolCountLabel(MaterialKind.reviewer, 11), '11 reviewers');
      expect(toolCountLabel(MaterialKind.quiz, 8), '8 quizzes');
      expect(toolCountLabel(MaterialKind.flashcards, 5), '5 sets');
      expect(toolCountLabel(MaterialKind.mindMap, 6), '6 maps');
      expect(toolCountLabel(MaterialKind.reviewer, 1), '1 reviewer');
      expect(toolCountLabel(MaterialKind.quiz, 1), '1 quiz');
      expect(toolCountLabel(MaterialKind.flashcards, 1), '1 set');
      expect(toolCountLabel(MaterialKind.mindMap, 1), '1 map');
      expect(toolCountLabel(MaterialKind.quiz, 0), '0 quizzes');
      expect(toolCountLabel(MaterialKind.flashcards, 0), '0 sets');
    });

    test('createdLabel counts calendar days, not hours', () {
      final now = DateTime(2026, 11, 24, 0, 5);
      expect(createdLabel(now, now), 'Created today');
      expect(createdLabel(DateTime(2026, 11, 24), now), 'Created today');
      // Six minutes ago, but yesterday's date.
      expect(
        createdLabel(DateTime(2026, 11, 23, 23, 59), now),
        'Created yesterday',
      );
      expect(
        createdLabel(DateTime(2026, 11, 22, 23, 59), now),
        'Created 2 days ago',
      );
      expect(
        createdLabel(DateTime(2026, 11, 1, 8), now),
        'Created 23 days ago',
      );
      // A date ahead of the clock still reads as today.
      expect(createdLabel(DateTime(2026, 11, 26), now), 'Created today');
      // Across a month and a year.
      expect(
        createdLabel(DateTime(2025, 12, 31), DateTime(2026, 1, 2)),
        'Created 2 days ago',
      );
    });

    test('sizeLabel writes MB like the design, one decimal only if needed', () {
      const mb = 1024 * 1024;
      expect(sizeLabel(0), '0 B');
      expect(sizeLabel(-5), '0 B');
      expect(sizeLabel(512), '512 B');
      expect(sizeLabel(1024), '1 KB');
      expect(sizeLabel(1536), '1.5 KB');
      expect(sizeLabel(900 * 1024), '900 KB');
      expect(sizeLabel(12 * mb), '12 MB');
      expect(sizeLabel(28 * mb), '28 MB');
      expect(sizeLabel(mb + mb ~/ 2), '1.5 MB');
      expect(sizeLabel(120 * mb), '120 MB');
      expect(sizeLabel(1024 * mb), '1 GB');
      expect(sizeLabel(1280 * mb), '1.3 GB');
      expect(sizeLabel(123456789), '117.7 MB');
    });

    test('materials route to the reader or the study tools', () {
      StudyMaterial of(MaterialKind kind) => material('x', kind);
      expect(materialRoute(of(MaterialKind.reviewer)), '/study/reader/x');
      expect(materialRoute(of(MaterialKind.mindMap)), '/study/mind-map/x');
      expect(materialRoute(of(MaterialKind.quiz)), '/study/tool/quiz');
      expect(materialRoute(of(MaterialKind.flashcards)), '/study/flashcards/x');
    });

    test('every kind has a tool icon and a row icon', () {
      expect(toolIcon(MaterialKind.reviewer), AppIcons.bookOpen);
      expect(toolIcon(MaterialKind.quiz), AppIcons.clipboardCheck);
      expect(toolIcon(MaterialKind.flashcards), AppIcons.layers);
      expect(toolIcon(MaterialKind.mindMap), AppIcons.network);
      expect(materialIcon(MaterialKind.reviewer), AppIcons.fileText);
      expect(materialIcon(MaterialKind.quiz), AppIcons.fileText);
      expect(materialIcon(MaterialKind.flashcards), AppIcons.layers);
      expect(materialIcon(MaterialKind.mindMap), AppIcons.network);
    });
  });
}
