/// Shared helpers for the quiz wizard tests (114-118): open the signed-in app
/// on a wizard step with fake data.
library;

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/features/create/application/quiz_draft_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

export '../home/home_test_helpers.dart'
    show container, emptyConfig, errorConfig, location, router;

/// The smallest and the design's phone.
const wizardSizes = [Size(360, 640), Size(428, 926)];

/// Opens the signed-in app and pushes [route] on Home.
Future<void> pumpWizard(
  WidgetTester tester,
  String route, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) => pumpHome(
  tester,
  config: config,
  size: size,
  location: route,
  overrides: overrides,
);

QuizDraft draftOf(WidgetTester tester) =>
    container(tester).read(quizDraftProvider);

QuizDraftController draftController(WidgetTester tester) =>
    container(tester).read(quizDraftProvider.notifier);
