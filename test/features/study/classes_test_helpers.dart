/// Shared helpers for the My Classes (93) and Course overview (85) tests: a
/// small router with the destinations the screens push to, and repositories
/// whose answers a test can script.
library;

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/layout/screen_background.dart';
import 'package:classmeet/data/fakes/fake_class_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_material_repository.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/class_repository.dart';
import 'package:classmeet/data/repositories/material_repository.dart';
import 'package:classmeet/features/study/presentation/screens/course_overview_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/my_classes_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const emptyConfig = FakeConfig(
  scenario: FakeScenario.empty,
  latency: Duration.zero,
);
const errorConfig = FakeConfig(
  scenario: FakeScenario.error,
  latency: Duration.zero,
);

/// Every answer takes two seconds: a screen shows its loader meanwhile.
const slowConfig = FakeConfig(latency: Duration(seconds: 2));

/// The My Classes tab as the Study screen hosts it: only the body, on the
/// doodle background.
class StudyTabHost extends StatelessWidget {
  const StudyTabHost({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: ScreenBackground(child: MyClassesTab()));
  }
}

/// A page standing in for a screen another task builds: it shows its [name]
/// and the location it was opened at.
class RouteStub extends StatelessWidget {
  const RouteStub(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('stub: $name')));
  }
}

/// Opens [home] (the tab by default) in an app with a router that knows every
/// path the two screens push to: Join a class, the class page, the course
/// overview (the real screen), Add reviewer, the reader and the study tools. Returns the router,
/// so a test can read where it is.
///
/// [open] is pushed over [home] once it is up, so Back has somewhere to go;
/// [initialLocation] starts the app there instead, with nothing underneath.
/// Pass `settle: false` for a screen that is loading (a loader never settles).
Future<GoRouter> pumpStudy(
  WidgetTester tester, {
  Widget home = const StudyTabHost(),
  String initialLocation = '/',
  String? open,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: Routes.study, builder: (_, _) => const RouteStub('study')),
      GoRoute(
        path: Routes.joinClass,
        builder: (_, _) => const RouteStub('join class'),
      ),
      GoRoute(
        path: '/study/class/:classId',
        builder: (_, state) =>
            RouteStub('class ${state.pathParameters['classId']}'),
      ),
      GoRoute(
        path: '/study/review-center/:centerId',
        builder: (_, state) =>
            RouteStub('review center ${state.pathParameters['centerId']}'),
      ),
      GoRoute(
        path: '/study/course/:courseId',
        builder: (_, state) =>
            CourseOverviewScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        path: Routes.addReviewer,
        builder: (_, _) => const RouteStub('add reviewer'),
      ),
      GoRoute(
        path: '/study/reader/:materialId',
        builder: (_, state) =>
            RouteStub('reader ${state.pathParameters['materialId']}'),
      ),
      GoRoute(
        path: '/study/tool/:tool',
        builder: (_, state) =>
            RouteStub('tool ${state.pathParameters['tool']}'),
      ),
      GoRoute(
        path: Routes.studyPlan,
        builder: (_, _) => const RouteStub('study plan'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(config), ...overrides],
      retry: (_, _) => null,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  if (open != null) {
    router.push<void>(open).ignore();
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
  return router;
}

/// The top-most location, pushed routes included.
String location(GoRouter router) => router.state.uri.toString();

/// What an inline gap (WidgetSpan) adds to a span's plain text: U+FFFC.
final _placeholder = String.fromCharCode(0xFFFC);

/// A one-line rich text by its visible text, with the inline gaps (WidgetSpan
/// placeholders) read as spaces: the source line of a reviewer.
Finder richLine(String text) => find.byWidgetPredicate(
  (w) =>
      w is RichText &&
      w.text
              .toPlainText(includeSemanticsLabels: false)
              .replaceAll(_placeholder, ' ') ==
          text,
);

/// A [ClassRepository] over the sample classes whose answers a test scripts.
/// Calls count in [classListCalls] and [classCalls].
class ScriptedClasses implements ClassRepository {
  ScriptedClasses({this.onFetchClasses, this.onFetchClass})
    : _inner = FakeClassRepository(FakeConfig.instant);

  final FakeClassRepository _inner;

  /// Replaces [fetchClasses] when set.
  Future<List<StudyClass>> Function()? onFetchClasses;

  /// Replaces [fetchClass] when set.
  Future<StudyClass> Function(String classId)? onFetchClass;

  int classListCalls = 0;
  int classCalls = 0;

  @override
  Future<List<StudyClass>> fetchClasses() {
    classListCalls++;
    return onFetchClasses?.call() ?? _inner.fetchClasses();
  }

  @override
  Future<StudyClass> fetchClass(String classId) {
    classCalls++;
    return onFetchClass?.call(classId) ?? _inner.fetchClass(classId);
  }

  @override
  Future<StudyClass> findClassByCode(String code) =>
      _inner.findClassByCode(code);

  @override
  Future<StudyClass> joinClass(String code) => _inner.joinClass(code);
}

/// A [MaterialRepository] over the sample library whose reviewer list a test
/// scripts. Calls count in [materialCalls].
class ScriptedMaterials implements MaterialRepository {
  ScriptedMaterials({this.onFetchMaterials})
    : _inner = FakeMaterialRepository(FakeConfig.instant);

  final FakeMaterialRepository _inner;

  /// Replaces [fetchMaterials] when set.
  Future<List<StudyMaterial>> Function(String? classId, MaterialKind? kind)?
  onFetchMaterials;

  int materialCalls = 0;

  @override
  Future<List<StudyMaterial>> fetchMaterials({
    String? classId,
    MaterialKind? kind,
  }) {
    materialCalls++;
    return onFetchMaterials?.call(classId, kind) ??
        _inner.fetchMaterials(classId: classId, kind: kind);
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

Override usingClasses(ClassRepository repo) =>
    classRepositoryProvider.overrideWithValue(repo);

Override usingMaterials(MaterialRepository repo) =>
    materialRepositoryProvider.overrideWithValue(repo);
