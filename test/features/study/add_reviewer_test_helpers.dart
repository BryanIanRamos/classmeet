/// Shared helpers for the Add reviewer (86) tests: repositories that can be
/// held, failed and counted, and a router harness with the pages the screen
/// leads to.
library;

import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/device/note_picker.dart';
import 'package:classmeet/data/fakes/fake_class_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_material_repository.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/class_repository.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/add_reviewer_controller.dart';
import 'package:classmeet/features/study/presentation/screens/add_reviewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// One upload the test drives by hand: it stays where the test puts it.
class UploadHandle {
  UploadHandle(this.fileName, this.totalBytes) {
    controller = StreamController<UploadItem>(onCancel: () => cancelled = true);
  }

  final String fileName;
  final int totalBytes;
  late final StreamController<UploadItem> controller;

  /// The screen stopped listening.
  bool cancelled = false;

  bool get hasListener => controller.hasListener;

  /// Reports [fraction] (0 to 1) of the bytes as sent.
  void progress(double fraction) => controller.add(
    UploadItem(
      fileName: fileName,
      sentBytes: (totalBytes * fraction).round(),
      totalBytes: totalBytes,
    ),
  );

  /// Reports every byte sent and ends the stream.
  void finish() {
    progress(1);
    unawaited(controller.close());
  }

  /// The stream fails.
  void fail() => controller.addError(const RepositoryException('upload'));

  /// The stream ends where it is.
  void end() => unawaited(controller.close());
}

/// What `createReviewer` was called with.
typedef CreateCall = ({String classId, String title, List<UploadItem> uploads});

/// The fake materials, with uploads that can be driven by hand
/// ([manualUploads]), a create that can be held ([createGate]) or made to
/// fail ([failCreates]), and a record of the calls.
class StubMaterials implements MaterialRepository {
  StubMaterials({
    FakeConfig config = FakeConfig.instant,
    this.manualUploads = false,
    this.failCreates = 0,
    this.throwOnUpload = false,
  }) : _fake = FakeMaterialRepository(config);

  final FakeMaterialRepository _fake;

  /// `upload` returns a stream for the test to drive, see [handles].
  final bool manualUploads;

  /// The first this many `createReviewer` calls fail.
  final int failCreates;

  /// `upload` itself throws, instead of returning a stream.
  final bool throwOnUpload;

  /// One per `upload` call, in order (with [manualUploads]).
  final handles = <UploadHandle>[];

  final createCalls = <CreateCall>[];

  /// While set, `createReviewer` waits for it.
  Completer<void>? createGate;

  UploadHandle get lastHandle => handles.last;

  @override
  Stream<UploadItem> upload(String fileName, int totalBytes) {
    if (throwOnUpload) throw StateError('upload() threw');
    if (!manualUploads) return _fake.upload(fileName, totalBytes);
    final handle = UploadHandle(fileName, totalBytes);
    handles.add(handle);
    return handle.controller.stream;
  }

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
  }) async {
    createCalls.add((classId: classId, title: title, uploads: uploads));
    await createGate?.future;
    if (createCalls.length <= failCreates) {
      throw const RepositoryException('create failed');
    }
    return _fake.createReviewer(
      classId: classId,
      title: title,
      uploads: uploads,
    );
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
}

/// The fake classes (or [classes]), held at [gate] and failing [failFetches]
/// times.
class StubClasses implements ClassRepository {
  StubClasses({
    this.failFetches = 0,
    this.gate,
    this.classes,
    FakeConfig config = FakeConfig.instant,
  }) : _fake = FakeClassRepository(config);

  final FakeClassRepository _fake;

  /// Served instead of the sample classes.
  final List<StudyClass>? classes;

  /// The first this many `fetchClasses` calls fail.
  final int failFetches;

  /// While set, `fetchClasses` waits for it.
  Completer<void>? gate;

  /// The next `fetchClasses` call fails.
  bool failNext = false;

  int fetchCalls = 0;

  @override
  Future<List<StudyClass>> fetchClasses() async {
    final call = ++fetchCalls;
    final fails = failNext || call <= failFetches;
    failNext = false;
    await gate?.future;
    if (fails) throw const RepositoryException('classes');
    return classes ?? await _fake.fetchClasses();
  }

  @override
  Future<StudyClass> fetchClass(String classId) => _fake.fetchClass(classId);

  @override
  Future<StudyClass> findClassByCode(String code) =>
      _fake.findClassByCode(code);

  @override
  Future<StudyClass> joinClass(String code) => _fake.joinClass(code);
}

/// The sample classes' titles, in the order the fake serves them.
const classTitles = [
  'Introduction to Computing',
  'Visual Computing Fundamentals',
  'Computer Human Interaction',
];

const emptyConfig = FakeConfig(
  scenario: FakeScenario.empty,
  latency: Duration.zero,
);
const errorConfig = FakeConfig(
  scenario: FakeScenario.error,
  latency: Duration.zero,
);

/// A picker the test answers by hand: each open waits until [answer].
class StubPicker implements NotePicker {
  final opened = <String>[];
  final _answers = <Completer<PickedNote?>>[];

  /// When set, every open fails with it.
  Object? failWith;

  Future<PickedNote?> _open(String what) {
    opened.add(what);
    if (failWith case final error?) return Future.error(error);
    final answer = Completer<PickedNote?>();
    _answers.add(answer);
    return answer.future;
  }

  @override
  Future<PickedNote?> takePhoto() => _open('camera');

  @override
  Future<PickedNote?> chooseFile() => _open('files');

  @override
  Future<PickedNote?> choosePhoto() => _open('gallery');

  /// The latest open picker returns [note] (null: the student backed out).
  Future<void> answer(PickedNote? note) async {
    _answers.last.complete(note);
    await pumpEventQueue();
  }
}

/// A container with the controller listened to (it is auto-disposed), the
/// way the screen holds it.
class ControllerHarness {
  ControllerHarness._(this.container, this.subscription);

  /// Opens the controller and lets the classes load.
  static Future<ControllerHarness> open({
    StubMaterials? materials,
    ClassRepository? classes,
    NotePicker? picker,
    FakeConfig config = FakeConfig.instant,
    bool settle = true,
  }) async {
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        if (picker != null) notePickerProvider.overrideWithValue(picker),
        if (materials != null)
          materialRepositoryProvider.overrideWithValue(materials),
        if (classes != null) classRepositoryProvider.overrideWithValue(classes),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      addReviewerControllerProvider,
      (_, _) {},
    );
    final harness = ControllerHarness._(container, subscription);
    if (settle) await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final ProviderSubscription<AddReviewerState> subscription;

  AddReviewerController get controller =>
      container.read(addReviewerControllerProvider.notifier);

  AddReviewerState get state => subscription.read();

  /// Stops listening, as leaving the screen does.
  void leave() => subscription.close();
}

/// A page to start from, so there is a route to go back to.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('start'));
}

/// Stands for the reader and Join a class: shows where it is.
class StubPage extends StatelessWidget {
  const StubPage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(text));
}

/// The screen in a router with the pages it leads to, opened on top of a
/// start page: `/study` (text "start"), `/study/add`, the reader (text
/// "reader" and the material id) and Join a class (text "join").
class ScreenHarness {
  ScreenHarness._(this.tester, this.router);

  final WidgetTester tester;
  final GoRouter router;

  static Future<ScreenHarness> open(
    WidgetTester tester, {
    Size size = const Size(428, 926),
    double keyboard = 0,
    FakeConfig config = FakeConfig.instant,
    StubMaterials? materials,
    ClassRepository? classes,
    List<Override> overrides = const [],
    bool settle = true,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
    addTearDown(tester.view.resetViewInsets);

    final router = GoRouter(
      initialLocation: Routes.study,
      routes: [
        GoRoute(
          path: Routes.study,
          builder: (_, _) => const _Start(),
          routes: [
            GoRoute(
              path: 'add',
              builder: (_, _) => const AddReviewerScreen(),
              routes: [
                GoRoute(
                  path: 'more',
                  builder: (_, _) => const StubPage('more'),
                ),
              ],
            ),
            GoRoute(
              path: 'reader/:materialId',
              builder: (_, state) =>
                  StubPage('reader ${state.pathParameters['materialId']}'),
            ),
            GoRoute(path: 'write', builder: (_, _) => const StubPage('write')),
          ],
        ),
        GoRoute(
          path: Routes.joinClass,
          builder: (_, _) => const StubPage('join'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fakeConfigProvider.overrideWithValue(config),
          if (materials != null)
            materialRepositoryProvider.overrideWithValue(materials),
          if (classes != null)
            classRepositoryProvider.overrideWithValue(classes),
          ...overrides,
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push(Routes.addReviewer));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
    return ScreenHarness._(tester, router);
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(AddReviewerScreen)));

  AddReviewerController get controller =>
      container.read(addReviewerControllerProvider.notifier);

  AddReviewerState get state => container.read(addReviewerControllerProvider);

  /// The path of the page on top.
  String get location => router.state.uri.path;

  /// Pumps twice: a stream event is delivered on the first, the rebuild it
  /// causes is built on the second.
  Future<void> flush() async {
    await tester.pump();
    await tester.pump();
  }
}
