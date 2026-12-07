import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/application/join_preview_controller.dart';
import 'package:classmeet/features/home/application/scan_class_controller.dart';
import 'package:classmeet/features/home/presentation/screens/join_class_preview_screen.dart';
import 'package:classmeet/features/home/presentation/screens/join_class_screen.dart';
import 'package:classmeet/features/home/presentation/screens/joined_class_screen.dart';
import 'package:classmeet/features/home/presentation/screens/scan_class_screen.dart';
import 'package:classmeet/features/home/presentation/widgets/join_class_card.dart';
import 'package:classmeet/features/home/presentation/widgets/join_visibility_row.dart';
import 'package:classmeet/features/home/presentation/widgets/scan_viewfinder.dart';
import 'package:classmeet/features/study/presentation/screens/course_overview_screen.dart';
import 'package:classmeet/features/study/presentation/screens/study_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'home_test_helpers.dart';
import 'join_test_helpers.dart';

final _preview = Routes.joinClassPreview(sampleClassCode);

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

AppButton _appButton(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label));

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Opens [location] over Join a class, as the app does.
Future<void> _over13(
  WidgetTester tester,
  String location, {
  List<Override> overrides = const [],
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  await pumpHome(
    tester,
    location: Routes.joinClass,
    overrides: overrides,
    config: config,
    size: size,
  );
  router(tester).push(location).ignore();
  await tester.pumpAndSettle();
}

Future<List<String>> _joinedIds(WidgetTester tester) async => [
  for (final c in await container(
    tester,
  ).read(classRepositoryProvider).fetchClasses())
    c.id,
];

/// The status page's card at (24, 66), 380 × 126.
void _expectCard(WidgetTester tester) {
  final card = tester.getRect(find.byType(AppStatusCard));
  expect(card.topLeft, const Offset(24, 48 + 18));
  expect(card.size, const Size(380, 126));
}

void main() {
  setUpAll(loadAppFonts);

  group('CF1 Is this your class?', () {
    testWidgets('the class, what the teacher sees and what stays private', (
      tester,
    ) async {
      await _over13(tester, _preview);
      for (final text in [
        'Join a class',
        'Is this your class?',
        'ITE16 · Database Management Systems',
        'Prof. Dave Ramos · Caraga State University',
        '1st semester 2026–27 · 38 students',
        'Your teacher will see',
        'Your name and student number',
        'Shown on the class list',
        'Your scores on class quizzes',
        'Only quizzes assigned in this class',
        'Your progress on class materials',
        'Opened and practiced',
        'Stays private',
        'Your own reviewers and personal quizzes',
        'Friends, groups, and Daily 5 results',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final rows = tester
          .widgetList<JoinVisibilityRow>(find.byType(JoinVisibilityRow))
          .toList();
      expect(rows.map((r) => r.icon), [
        AppIcons.circleUser,
        AppIcons.check,
        AppIcons.graduationCap,
        AppIcons.check,
        AppIcons.bookOpen,
      ]);
      final join = _appButton(tester, 'Join class');
      expect(
        (join.tone, join.style),
        (AppButtonTone.talonInk, AppButtonStyle.filled),
      );
      final notMine = _appButton(tester, 'Not my class');
      expect(notMine.style, AppButtonStyle.outline);
      expect(notMine.tone, AppButtonTone.sage);
      // Nothing is joined until the student says so.
      expect(await _joinedIds(tester), isNot(contains('ite16')));
    });

    testWidgets('geometry at 428', (tester) async {
      await _over13(tester, _preview);
      final heading = tester.getRect(find.text('Is this your class?'));
      expect(heading.topLeft, const Offset(20, 48 + 16));
      final card = tester.getRect(find.byType(JoinClassCard));
      expect(card.top, heading.bottom + 12);
      expect((card.left, card.width), (20, 388));
      final label = tester.getRect(find.text('Your teacher will see'));
      expect(label.top, card.bottom + 12);
      final first = tester.getRect(find.byType(JoinVisibilityRow).first);
      expect(first.top, label.bottom + 12);
      expect(
        tester.getSize(
          find.descendant(
            of: find.byType(JoinVisibilityRow).first,
            matching: find.byType(Container),
          ),
        ),
        const Size.square(JoinVisibilityRow.tileSize),
      );

      final join = tester.getRect(_button('Join class'));
      final notMine = tester.getRect(_button('Not my class'));
      expect((join.left, join.width, join.height), (20, 388, 48));
      expect(notMine.top - join.bottom, 12);
      expect(notMine.bottom, 926 - 16);
    });

    testWidgets('Join class joins and opens "You\'re in" in its place', (
      tester,
    ) async {
      await _over13(tester, _preview);
      await _tap(tester, 'Join class');
      expect(location(tester), Routes.joinClassDone('ite16'));
      expect(find.byType(JoinedClassScreen), findsOneWidget);
      expect(await _joinedIds(tester), contains('ite16'));
      // CF1 is gone: Back leaves the join pages for My Classes.
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyClasses);
    });

    testWidgets('both buttons wait while joining; a failed join says so and '
        'can be tried again', (tester) async {
      final repo = GatedClasses(failJoin: true)..joinGate = Completer<void>();
      await _over13(tester, _preview, overrides: [usingClasses(repo)]);
      await tester.tap(_button('Join class'));
      await tester.pump();
      expect(_appButton(tester, 'Join class').onPressed, isNull);
      expect(_appButton(tester, 'Not my class').onPressed, isNull);
      // A second tap joins nothing more.
      await tester.tap(_button('Join class'), warnIfMissed: false);
      await tester.pump();
      expect(repo.joined, [sampleClassCode]);

      repo.joinGate!.complete();
      await tester.pumpAndSettle();
      expect(location(tester), _preview);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(JoinClassPreviewScreen.joinFailedTitle), findsOneWidget);
      expect(_appButton(tester, 'Join class').onPressed, isNotNull);

      repo
        ..failJoin = false
        ..joinGate = null;
      await _tap(tester, 'Join class');
      expect(location(tester), Routes.joinClassDone('ite16'));
    });

    testWidgets('leaving while it joins does not throw', (tester) async {
      final repo = GatedClasses()..joinGate = Completer<void>();
      await _over13(tester, _preview, overrides: [usingClasses(repo)]);
      await tester.tap(_button('Join class'));
      await tester.pump();
      router(tester).go(Routes.home);
      await tester.pumpAndSettle();
      repo.joinGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(location(tester), Routes.home);
    });

    testWidgets('Not my class and Back return to Join a class', (tester) async {
      await _over13(tester, _preview);
      await _tap(tester, 'Not my class');
      expect(location(tester), Routes.joinClass);
      expect(find.byType(JoinClassScreen), findsOneWidget);

      router(tester).push(_preview).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.joinClass);
    });

    testWidgets('Not my class from a scan skips the scanner', (tester) async {
      await _over13(tester, Routes.joinClassScan);
      await _tap(tester, ScanClassScreen.sampleLabel);
      expect(location(tester), _preview);
      await _tap(tester, 'Not my class');
      expect(location(tester), Routes.joinClass);
      expect(find.byType(ScanClassScreen), findsNothing);
    });

    testWidgets('a class already joined says so and opens My Classes', (
      tester,
    ) async {
      final repo = GatedClasses();
      await repo.joinQuietly(sampleClassCode);
      await _over13(tester, _preview, overrides: [usingClasses(repo)]);
      expect(find.text(JoinClassPreviewScreen.alreadyHeading), findsOneWidget);
      expect(find.text('Is this your class?'), findsNothing);
      expect(_button('Join class'), findsNothing);
      await _tap(tester, 'Open My Classes');
      expect(location(tester), Routes.studyClasses);
      expect(repo.joined, isEmpty);
    });

    testWidgets('an unknown code, or a failed lookup, shows a retryable '
        'error and keeps Join class off', (tester) async {
      await _over13(tester, Routes.joinClassPreview('NOPE-0000'));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_appButton(tester, 'Join class').onPressed, isNull);
      expect(_appButton(tester, 'Not my class').onPressed, isNotNull);

      await _over13(tester, _preview, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('a deep link opens it with Join a class under it', (
      tester,
    ) async {
      await pumpHome(tester, location: _preview);
      expect(find.byType(JoinClassPreviewScreen), findsOneWidget);
      await _tap(tester, 'Not my class');
      expect(location(tester), Routes.joinClass);
    });

    test('the card lines', () {
      const bare = StudyClass(
        id: 'x',
        code: 'X1',
        title: 'Title',
        teacher: 'Prof. X',
      );
      expect(JoinClassCard.teacherLineOf(bare), 'Prof. X');
      expect(JoinClassCard.termLineOf(bare), isNull);
      expect(
        JoinClassCard.termLineOf(bare.copyWith(studentCount: 1)),
        '1 student',
      );
      expect(JoinClassCard.termLineOf(bare.copyWith(term: 'Summer')), 'Summer');
    });
  });

  group('CS1 Scan class QR', () {
    testWidgets('the card, the viewfinder and the actions', (tester) async {
      await _over13(tester, Routes.joinClassScan);
      for (final text in [
        'Scan class QR',
        'JOIN A CLASS',
        'Scan your class code',
        'Center the QR code shared by your instructor in the viewfinder.',
        'VIEWFINDER',
        'Ready to scan',
        'Try sample code',
        'Enter code instead',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect((card.tone, card.icon), (AppStatusTone.sage, AppIcons.scanQrCode));
      _expectCard(tester);
      final viewfinder = tester.getRect(find.byType(ScanViewfinder));
      expect(viewfinder.top, 48 + 18 + 126 + 20);
      expect(viewfinder.size, const Size(380, 214));
      final sample = tester.getRect(_button('Try sample code'));
      final enter = tester.getRect(_button('Enter code instead'));
      expect(sample.size, const Size(380, 48));
      expect(enter.top - sample.bottom, 8);
    });

    testWidgets('Try sample code opens the sample class preview', (
      tester,
    ) async {
      await _over13(tester, Routes.joinClassScan);
      await _tap(tester, 'Try sample code');
      expect(location(tester), _preview);
      expect(find.byType(JoinClassPreviewScreen), findsOneWidget);
      // Back returns to the scanner.
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.joinClassScan);
    });

    testWidgets('Enter code instead and Back return to Join a class', (
      tester,
    ) async {
      await _over13(tester, Routes.joinClassScan);
      await _tap(tester, 'Enter code instead');
      expect(location(tester), Routes.joinClass);

      router(tester).push(Routes.joinClassScan).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.joinClass);
    });

    testWidgets('a scanned class code opens its preview', (tester) async {
      await _over13(tester, Routes.joinClassScanned(sampleClassCode));
      expect(location(tester), _preview);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.byType(ScanClassScreen), findsOneWidget);
      expect(find.text('Scan your class code'), findsOneWidget);
    });

    testWidgets('the viewfinder says it is checking, and the sample waits', (
      tester,
    ) async {
      final repo = GatedClasses()..lookupGate = Completer<void>();
      await _over13(
        tester,
        Routes.joinClassScanned('NOPE-0000'),
        overrides: [usingClasses(repo)],
      );
      expect(find.text(ScanClassScreen.checkingLabel), findsOneWidget);
      expect(_appButton(tester, 'Try sample code').onPressed, isNull);
      repo.lookupGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Try another class code'), findsOneWidget);
    });
  });

  group('CS2 Try another class code', () {
    final unknown = Routes.joinClassScanned('NOPE-0000');

    testWidgets('an unknown code: the Talon card and the actions', (
      tester,
    ) async {
      await _over13(tester, unknown);
      for (final text in [
        'Scan class QR',
        'CODE NOT RECOGNIZED',
        'Try another class code',
        'This code is invalid or has expired. Ask your instructor for a '
            'current code.',
        'Scan again',
        'Enter code instead',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.talon);
      expect(card.icon, AppIcons.triangleAlert);
      _expectCard(tester);
      expect(find.byType(ScanViewfinder), findsNothing);
      expect(location(tester), unknown);
    });

    testWidgets('Scan again, Back and system back return to the viewfinder', (
      tester,
    ) async {
      await _over13(tester, unknown);
      await _tap(tester, 'Scan again');
      expect(find.byType(ScanViewfinder), findsOneWidget);

      for (final back in <Future<void> Function()>[
        () => tester.tap(find.byIcon(AppIcons.chevronLeft)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await _over13(tester, unknown);
        expect(find.text('Try another class code'), findsOneWidget);
        await back();
        await tester.pumpAndSettle();
        expect(find.byType(ScanClassScreen), findsOneWidget);
        expect(find.byType(ScanViewfinder), findsOneWidget);
      }
    });

    testWidgets('Enter code instead returns to Join a class', (tester) async {
      await _over13(tester, unknown);
      await _tap(tester, 'Enter code instead');
      expect(location(tester), Routes.joinClass);
    });

    testWidgets('a failed check reads the same', (tester) async {
      await _over13(
        tester,
        Routes.joinClassScanned(sampleClassCode),
        config: errorConfig,
      );
      expect(find.text('Try another class code'), findsOneWidget);
    });
  });

  group("CS3 You're in", () {
    final done = Routes.joinClassDone('ite16');

    testWidgets('the card, the row and the action', (tester) async {
      await _over13(tester, done);
      for (final text in [
        'Join a class',
        'CLASS JOINED',
        "You're in",
        'You now have access to your class materials and quizzes.',
        'View class announcements and shared work',
        'Open My Classes',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.sage);
      expect(card.icon, AppIcons.graduationCap);
      _expectCard(tester);
      final row = tester.getRect(find.byType(AppInfoRow));
      expect(row.top, 48 + 18 + 126 + 20);
      expect(row.size, const Size(380, 69));
      expect(_button('Enter code instead'), findsNothing);
    });

    testWidgets('Open My Classes, Back and system back open My Classes', (
      tester,
    ) async {
      for (final leave in <Future<void> Function()>[
        () => _tap(tester, 'Open My Classes'),
        () => tester.tap(find.byIcon(AppIcons.chevronLeft)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await _over13(tester, done);
        await leave();
        await tester.pumpAndSettle();
        expect(location(tester), Routes.studyClasses);
        expect(find.byType(StudyScreen), findsOneWidget);
      }
    });

    testWidgets('the My Classes row opens the class', (tester) async {
      await _over13(tester, done);
      await tester.tap(find.byType(AppInfoRow));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.course('ite16'));
      expect(find.byType(CourseOverviewScreen), findsOneWidget);
    });
  });

  group('controllers', () {
    ProviderContainer makeContainer(List<Override> overrides) {
      final container = ProviderContainer(
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          ...overrides,
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('joining reloads My Classes and returns the class', () async {
      final container = makeContainer(const []);
      final provider = joinPreviewControllerProvider(sampleClassCode);
      container.listen(provider, (_, _) {});
      final joined = await container.read(provider.notifier).join();
      expect(joined?.id, 'ite16');
      expect(container.read(provider).joining, isFalse);
      final preview = await container.read(
        joinPreviewProvider(sampleClassCode).future,
      );
      expect(preview.alreadyJoined, isTrue);
    });

    test('a scan of a class says so; anything else is not recognized until '
        'scanned again', () async {
      final container = makeContainer(const []);
      container.listen(scanClassControllerProvider, (_, _) {});
      final scan = container.read(scanClassControllerProvider.notifier);
      expect(await scan.scanned(' ${sampleClassCode.toLowerCase()} '), isTrue);
      expect(
        container.read(scanClassControllerProvider).notRecognized,
        isFalse,
      );
      expect(await scan.scanned('NOPE'), isFalse);
      expect(container.read(scanClassControllerProvider).notRecognized, isTrue);
      scan.scanAgain();
      expect(
        container.read(scanClassControllerProvider).notRecognized,
        isFalse,
      );
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      final wide = size.width.round();
      for (final (name, path) in [
        ('CF1', _preview),
        ('CS1', Routes.joinClassScan),
        ('CS2', Routes.joinClassScanned('NOPE-0000')),
        ('CS3', Routes.joinClassDone('ite16')),
      ]) {
        testWidgets('$name fits $wide wide, large text', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _over13(tester, path, size: size);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
