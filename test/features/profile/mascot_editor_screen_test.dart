import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/features/profile/application/mascot_providers.dart';
import 'package:classmeet/features/profile/presentation/screens/mascot_editor_screen.dart';
import 'package:classmeet/features/profile/presentation/widgets/owl_copy.dart';
import 'package:classmeet/features/profile/presentation/widgets/owl_swatch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show useSize;

/// "My owl" (D-44): dress the owl, pick vibes, a motto and a subject.

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(tester, config: config, size: size, location: Routes.mascot);
}

final _page = find.byType(Scrollable).first;

Future<void> _show(WidgetTester tester, Finder finder) =>
    tester.scrollUntilVisible(finder, 200, scrollable: _page);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _canSave(WidgetTester tester) =>
    tester
        .widget<AppButton>(find.byKey(MascotEditorScreen.saveKey))
        .onPressed !=
    null;

AppChip _chip(WidgetTester tester, Key key) =>
    tester.widget<AppChip>(find.byKey(key));

Future<Mascot> _mine(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  return container.read(myMascotProvider.future);
}

void main() {
  testWidgets('shows the owl, the tabs, vibes, motto, subject and traits', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text(MascotEditorScreen.title), findsOneWidget);
    expect(find.bySemanticsLabel(MascotEditorScreen.owlLabel), findsOneWidget);
    for (final tab in MascotEditorScreen.tabs) {
      expect(find.text(tab), findsOneWidget);
    }
    expect(find.text(MascotEditorScreen.vibesLineOf(2)), findsOneWidget);
    expect(
      find.text('Small steps, every day.', skipOffstage: false),
      findsOneWidget,
    );
    await _show(tester, find.text(OwlCopy.traitOf(StudyTrait.helper)));
    expect(find.text(MascotEditorScreen.traitsLine), findsOneWidget);
    expect(_canSave(tester), isFalse);
  });

  testWidgets('a hat: earned ones put on, a locked one says what earns it', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, find.text('Hat'));
    final crown = MascotEditorScreen.pieceKeyOf(OwlHat.crown);
    expect(
      _chip(tester, crown).label,
      MascotEditorScreen.chipLabelOf(OwlHat.crown, owned: false),
    );
    expect(_chip(tester, crown).label, 'Crown · 30-day streak');
    expect(_chip(tester, crown).onSelected, isNull);
    await _tap(
      tester,
      find.byKey(MascotEditorScreen.pieceKeyOf(OwlHat.beanie)),
    );
    expect(
      _chip(tester, MascotEditorScreen.pieceKeyOf(OwlHat.beanie)).selected,
      isTrue,
    );
    expect(_canSave(tester), isTrue);

    await _tap(tester, find.byKey(MascotEditorScreen.saveKey));
    // Back where the student came from.
    expect(find.byType(MascotEditorScreen), findsNothing);
    expect((await _mine(tester)).look.hat, OwlHat.beanie);
  });

  testWidgets('colours: a locked swatch ignores taps, an earned one is worn', (
    tester,
  ) async {
    await _open(tester);
    expect(find.textContaining('Slate · 500 study points'), findsOneWidget);
    await _tap(
      tester,
      find.byKey(MascotEditorScreen.pieceKeyOf(OwlFeathers.slate)),
    );
    expect(_canSave(tester), isFalse);
    await _tap(
      tester,
      find.byKey(MascotEditorScreen.pieceKeyOf(OwlFeathers.forest)),
    );
    expect(
      tester
          .widget<OwlSwatch>(
            find.byKey(MascotEditorScreen.pieceKeyOf(OwlFeathers.forest)),
          )
          .selected,
      isTrue,
    );
    expect(_canSave(tester), isTrue);
  });

  testWidgets('vibes: a third fills them, the rest wait', (tester) async {
    await _open(tester);
    await _tap(
      tester,
      find.byKey(MascotEditorScreen.vibeKeyOf(StudyVibe.nightOwl)),
    );
    expect(find.text(MascotEditorScreen.vibesLineOf(3)), findsOneWidget);
    expect(
      _chip(
        tester,
        MascotEditorScreen.vibeKeyOf(StudyVibe.deepDiver),
      ).onSelected,
      isNull,
    );
    expect(
      _chip(
        tester,
        MascotEditorScreen.vibeKeyOf(StudyVibe.nightOwl),
      ).onSelected,
      isNotNull,
    );
  });

  testWidgets('motto and subject save', (tester) async {
    await _open(tester);
    final field = find.descendant(
      of: find.byKey(MascotEditorScreen.mottoKey),
      matching: find.byType(EditableText),
    );
    await _show(tester, field);
    await tester.enterText(field, 'Ask why twice.');
    await tester.pumpAndSettle();
    expect(
      find.text(MascotEditorScreen.mottoCountOf('Ask why twice.')),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(MascotEditorScreen.subjectKeyOf(null)));
    await _tap(tester, find.byKey(MascotEditorScreen.saveKey));
    final mine = await _mine(tester);
    expect(mine.motto, 'Ask why twice.');
    expect(mine.favouriteSubject, isNull);
  });

  testWidgets('empty: a new student has no vibes and no traits yet', (
    tester,
  ) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.empty,
        latency: Duration.zero,
      ),
    );
    expect(find.text(MascotEditorScreen.vibesLineOf(0)), findsOneWidget);
    await _show(tester, find.text(MascotEditorScreen.noTraits));
    expect(find.text(MascotEditorScreen.noTraits), findsOneWidget);
  });

  testWidgets('error: a failed load offers a retry', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.byKey(MascotEditorScreen.saveKey), findsNothing);
  });

  testWidgets('fits at 360 with every tab', (tester) async {
    await _open(tester, size: const Size(360, 740));
    for (final tab in MascotEditorScreen.tabs) {
      await _tap(tester, find.text(tab));
      expect(tester.takeException(), isNull);
    }
  });
}
