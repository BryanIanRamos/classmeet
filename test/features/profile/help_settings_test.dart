import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/models/support.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/help_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/help_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Settings → Help and feedback (GAP-74).

class _Profiles extends FakeProfileRepository {
  _Profiles() : super(FakeConfig.instant);

  bool fail = false;

  @override
  Future<void> sendFeedback({
    required FeedbackTopic topic,
    required String message,
  }) async {
    if (fail) throw const RepositoryException('stub');
    return super.sendFeedback(topic: topic, message: message);
  }
}

Future<void> _open(
  WidgetTester tester,
  _Profiles profiles, {
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await pumpHome(
    tester,
    size: size,
    location: Routes.settingsPage('help'),
    overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
  );
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _show(tester, finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _field = find.descendant(
  of: find.byKey(HelpSettingsScreen.messageKey),
  matching: find.byType(EditableText),
);

Future<void> _write(WidgetTester tester, String text) async {
  await _show(tester, _field);
  await tester.enterText(_field, text);
  await tester.pump();
}

void main() {
  testWidgets('questions open and close in place', (tester) async {
    await _open(tester, _Profiles());
    expect(find.text(HelpSettingsScreen.title), findsOneWidget);
    final (question, answer) = HelpSettingsScreen.faqs.first;
    expect(find.text(question), findsOneWidget);
    expect(find.text(answer), findsNothing);
    await _tap(tester, find.text(question));
    expect(find.text(answer), findsOneWidget);
    await _tap(tester, find.text(question));
    expect(find.text(answer), findsNothing);
  });

  testWidgets('says how to report a wrong answer', (tester) async {
    await _open(tester, _Profiles());
    await _show(tester, find.text(HelpSettingsScreen.reportLine));
    expect(find.text(HelpSettingsScreen.reportTitle), findsOneWidget);
    expect(
      tester
          .widget<AppChip>(
            find.byKey(
              HelpSettingsScreen.topicKeyOf(FeedbackTopic.wrongAnswer),
            ),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('a short message shows why and sends nothing', (tester) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    await _write(tester, 'too short');
    await _tap(tester, find.byKey(HelpSettingsScreen.sendKey));
    expect(find.text(HelpController.messageShort), findsOneWidget);
    expect(profiles.feedback, isEmpty);
  });

  testWidgets('sends the topic and message, then clears', (tester) async {
    final profiles = _Profiles();
    await _open(tester, profiles);
    await _tap(
      tester,
      find.byKey(HelpSettingsScreen.topicKeyOf(FeedbackTopic.idea)),
    );
    await _write(tester, '  A dark mode would be nice.  ');
    await _tap(tester, find.byKey(HelpSettingsScreen.sendKey));
    expect(profiles.feedback, hasLength(1));
    expect(profiles.feedback.single.topic, FeedbackTopic.idea);
    expect(profiles.feedback.single.message, 'A dark mode would be nice.');
    expect(find.text(HelpSettingsScreen.sentTitle), findsOneWidget);
    await _show(tester, _field);
    expect(tester.widget<EditableText>(_field).controller.text, isEmpty);

    await _write(tester, 'Something new');
    expect(find.text(HelpSettingsScreen.sentTitle), findsNothing);
  });

  testWidgets('a failed send keeps the message and says so', (tester) async {
    final profiles = _Profiles()..fail = true;
    await _open(tester, profiles);
    await _write(tester, 'The timer froze on question 3.');
    await _tap(tester, find.byKey(HelpSettingsScreen.sendKey));
    expect(find.text(HelpController.sendFailed), findsOneWidget);
    await _show(tester, _field);
    expect(
      tester.widget<EditableText>(_field).controller.text,
      'The timer froze on question 3.',
    );
    await _show(tester, find.byKey(HelpSettingsScreen.sendKey));
    expect(
      tester
          .widget<AppButton>(find.byKey(HelpSettingsScreen.sendKey))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('fits 360 with text ×1.3, every answer open', (tester) async {
    setTextScale(tester, 1.3);
    await _open(tester, _Profiles(), size: const Size(360, 640));
    for (var i = 0; i < HelpSettingsScreen.faqs.length; i++) {
      await _tap(tester, find.byKey(HelpSettingsScreen.faqKeyOf(i)));
    }
    await _show(tester, find.byKey(HelpSettingsScreen.sendKey));
    expect(tester.takeException(), isNull);
  });
}
