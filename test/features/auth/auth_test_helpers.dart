import 'dart:async';

import 'package:classmeet/app.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// Every auth call fails.
const authErrorConfig = FakeConfig(
  scenario: FakeScenario.error,
  latency: Duration.zero,
);

/// Opens the app signed out, then goes to [route] (pushed on top of the
/// welcome screen, so Back works).
Future<ProviderContainer> pumpAuth(
  WidgetTester tester,
  String route, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.signedOut),
      ...overrides,
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ClassMeetApp(),
    ),
  );
  await tester.pumpAndSettle();
  unawaited(container.read(routerProvider).push(route));
  await tester.pumpAndSettle();
  return container;
}

Future<void> type(WidgetTester tester, String placeholder, String text) async {
  final input = find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is AppTextField && w.placeholder == placeholder,
    ),
    matching: find.byType(EditableText),
  );
  await tester.enterText(input, text);
  await tester.pump();
}

AppButton button(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label));

Future<void> tapSpan(WidgetTester tester, String text) async {
  final rich = find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText().contains(text),
  );
  final target = tester.widget<RichText>(rich.first);
  void visit(InlineSpan span) {
    if (span is TextSpan) {
      if (span.text == text && span.recognizer is TapGestureRecognizer) {
        (span.recognizer! as TapGestureRecognizer).onTap!();
      }
      span.children?.forEach(visit);
    }
  }

  visit(target.text);
  await tester.pumpAndSettle();
}

String location(ProviderContainer c) => c
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .last
    .matchedLocation;
