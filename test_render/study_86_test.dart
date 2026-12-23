import 'dart:async';

import 'package:classmeet/data/device/note_picker.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_material_repository.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/add_reviewer_controller.dart';
import 'package:classmeet/features/study/presentation/screens/add_reviewer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The fake materials, except that one file never finishes: `IMG_2041.jpg`
/// stops at 40 %, as in the design (frame 86).
class _FrozenUploads implements MaterialRepository {
  _FrozenUploads({
    this.failUploads = false,
    this.failAll = false,
    this.failCreate = false,
  }) : _fake = FakeMaterialRepository(FakeConfig.instant);

  static const stuckName = 'IMG_2041.jpg';

  final FakeMaterialRepository _fake;

  /// The stuck file fails instead (for the failed-row render).
  final bool failUploads;

  /// Every upload fails ("Couldn't import the file", CS12).
  final bool failAll;

  /// Creating the reviewer fails (for the error notice).
  final bool failCreate;

  @override
  Stream<UploadItem> upload(String fileName, int totalBytes) {
    if (failAll || (failUploads && fileName == stuckName)) {
      return Stream<UploadItem>.error(StateError('upload failed'));
    }
    if (fileName != stuckName) return _fake.upload(fileName, totalBytes);
    // Never closed: the screen cancels it when it goes.
    return (StreamController<UploadItem>()..add(
          UploadItem(
            fileName: fileName,
            sentBytes: totalBytes * 2 ~/ 5,
            totalBytes: totalBytes,
          ),
        ))
        .stream;
  }

  @override
  Future<List<StudyMaterial>> fetchMaterials({
    String? classId,
    MaterialKind? kind,
  }) => _fake.fetchMaterials(classId: classId, kind: kind);

  @override
  Future<List<StudyMaterial>> fetchInProgress() => _fake.fetchInProgress();

  @override
  Future<List<StudyMaterial>> fetchRecent() => _fake.fetchRecent();

  @override
  Future<StudyMaterial> fetchMaterial(String materialId) =>
      _fake.fetchMaterial(materialId);

  @override
  Future<StudyMaterial> saveWrittenReviewer(
    ReviewerDraft draft, {
    String? materialId,
  }) => _fake.saveWrittenReviewer(draft, materialId: materialId);

  @override
  Future<StudyMaterial> createReviewer({
    required String classId,
    required String title,
    required List<UploadItem> uploads,
  }) {
    if (failCreate) throw const RepositoryException('create failed');
    return _fake.createReviewer(
      classId: classId,
      title: title,
      uploads: uploads,
    );
  }
}

AddReviewerController _controller(WidgetTester tester) =>
    ProviderScope.containerOf(
      tester.element(find.byType(AddReviewerScreen)),
    ).read(addReviewerControllerProvider.notifier);

/// The design's state: `IMG_2042.jpg` done and `IMG_2041.jpg` at 40 %, with
/// "Upload file" the tile used last.
Future<void> addDesignUploads(WidgetTester tester) async {
  _controller(tester)
    ..startUpload('IMG_2042.jpg', SampleNotePicker.photoBytes)
    ..startUpload(
      _FrozenUploads.stuckName,
      SampleNotePicker.photoBytes,
      source: AddReviewerSource.uploadFile,
    );
}

void main() {
  testWidgets('86 add reviewer', (tester) async {
    await renderScreen(
      tester,
      'study/86_add_reviewer',
      const AddReviewerScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        materialRepositoryProvider.overrideWithValue(_FrozenUploads()),
      ],
      fullPage: true,
      prepare: addDesignUploads,
    );
  });

  testWidgets("CS12 couldn't import the file", (tester) async {
    await renderScreen(
      tester,
      'classes-study/CS12_add_reviewer_couldn_t_import_the_file',
      const AddReviewerScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        materialRepositoryProvider.overrideWithValue(
          _FrozenUploads(failAll: true),
        ),
      ],
      prepare: (tester) async {
        _controller(tester).startUpload(
          'IMG_2042.jpg',
          SampleNotePicker.photoBytes,
          source: AddReviewerSource.uploadFile,
        );
      },
    );
  });

  // The states below have no reference: renders for reviewing the look.
  testWidgets('86 first visit, nothing added yet', (tester) async {
    await renderScreen(
      tester,
      'study/86_add_reviewer_empty',
      const AddReviewerScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true,
    );
  });

  testWidgets('86 a failed upload and a failed create', (tester) async {
    await renderScreen(
      tester,
      'study/86_add_reviewer_failed',
      const AddReviewerScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        materialRepositoryProvider.overrideWithValue(
          _FrozenUploads(failUploads: true, failCreate: true),
        ),
      ],
      fullPage: true,
      prepare: (tester) async {
        await addDesignUploads(tester);
        await tester.pumpAndSettle();
        // Back from "Couldn't import the file" (CS12) to the page.
        _controller(tester).dismissInterruption();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('86 in no class yet', (tester) async {
    await renderScreen(
      tester,
      'study/86_add_reviewer_no_classes',
      const AddReviewerScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.empty,
            latency: Duration.zero,
          ),
        ),
      ],
      fullPage: true,
      prepare: (tester) async {
        await _controller(tester).chooseFile();
      },
    );
  });

  testWidgets('86 classes failed to load', (tester) async {
    await renderScreen(
      tester,
      'study/86_add_reviewer_classes_error',
      const AddReviewerScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ),
      ],
      fullPage: true,
    );
  });
}
