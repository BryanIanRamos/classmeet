import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/review_center_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/leaderboard_screen.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/report_comment_screen.dart';
import 'package:classmeet/features/profile/application/edit_profile_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/badges_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/help_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/language_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/notification_settings_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/privacy_settings_screen.dart';
import 'package:classmeet/features/study/presentation/screens/all_materials_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_notes_screen.dart';
import 'package:classmeet/features/study/presentation/screens/review_coverage_screen.dart';
import 'package:classmeet/features/study/presentation/screens/review_program_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Pages that replaced "Coming soon" placeholders (Phase 37, no frames):
/// renders to look at by eye.
void main() {
  final overrides = [fakeConfigProvider.overrideWithValue(FakeConfig.instant)];

  testWidgets('edit profile', (tester) async {
    await renderScreen(
      tester,
      'gaps/01_edit_profile',
      const EditProfileScreen(),
      overrides: overrides,
      fullPage: true,
    );
  });

  testWidgets('edit profile: field errors', (tester) async {
    await renderScreen(
      tester,
      'gaps/02_edit_profile_errors',
      const EditProfileScreen(),
      overrides: overrides,
      prepare: (tester) async {
        final container = ProviderScope.containerOf(
          tester.element(find.byType(EditProfileScreen)),
        );
        final editor = container.read(editProfileProvider.notifier)
          ..setUsername('Br')
          ..setProgram('');
        await editor.save();
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('all materials', (tester) async {
    await renderScreen(
      tester,
      'gaps/03_all_materials',
      const AllMaterialsScreen(),
      overrides: overrides,
      fullPage: true,
    );
  });

  testWidgets('badges', (tester) async {
    await renderScreen(
      tester,
      'gaps/04_badges',
      const BadgesScreen(),
      overrides: overrides,
      fullPage: true,
    );
  });

  final reminding = [
    ...overrides,
    profileRepositoryProvider.overrideWithValue(_RoutineProfiles()),
  ];

  testWidgets('language settings', (tester) async {
    await renderScreen(
      tester,
      'gaps/05_language',
      const LanguageSettingsScreen(),
      overrides: reminding,
    );
  });

  testWidgets('notification settings', (tester) async {
    await renderScreen(
      tester,
      'gaps/06_notifications',
      const NotificationSettingsScreen(),
      overrides: reminding,
    );
  });

  testWidgets('privacy settings', (tester) async {
    await renderScreen(
      tester,
      'gaps/07_privacy',
      const PrivacySettingsScreen(),
      overrides: reminding,
    );
  });

  testWidgets('help settings', (tester) async {
    await renderScreen(
      tester,
      'gaps/08_help',
      const HelpSettingsScreen(),
      overrides: overrides,
    );
  });

  testWidgets('mistake question', (tester) async {
    await renderScreen(
      tester,
      'gaps/09_mistake_question',
      const MistakeQuestionScreen(questionId: '$sampleQuizId-q3'),
      overrides: overrides,
    );
  });

  testWidgets('reader notes', (tester) async {
    final reader = FakeReaderRepository(FakeConfig.instant);
    await tester.runAsync(() async {
      for (final (sentence, text, language) in const [
        (
          'A computer follows the input–process–output cycle.',
          'A computer takes in data, works on it, then gives you a result, '
              'like a calculator: you type numbers, it adds them, and shows '
              'the answer.',
          ExplainLanguage.english,
        ),
        (
          'RAM is volatile memory.',
          'Ang RAM ay temporary storage lang: kapag pinatay mo ang computer, '
              'nawawala ang laman nito.',
          ExplainLanguage.taglish,
        ),
      ]) {
        await reader.saveNote(
          SavedNote(
            materialId: 'week-1',
            sentence: sentence,
            text: text,
            language: language,
            savedAt: DateTime(2026, 12, 22),
          ),
        );
      }
    });
    await renderScreen(
      tester,
      'gaps/11_notes',
      const ReaderNotesScreen(materialId: 'week-1'),
      overrides: [
        ...overrides,
        readerRepositoryProvider.overrideWithValue(reader),
      ],
    );
  });

  testWidgets('review program', (tester) async {
    await renderScreen(
      tester,
      'gaps/12_review_program',
      const ReviewProgramScreen(centerId: cpaReviewButuan, programId: 'far'),
      overrides: overrides,
    );
  });

  testWidgets('exam coverage', (tester) async {
    await renderScreen(
      tester,
      'gaps/13_exam_coverage',
      const ReviewCoverageScreen(centerId: cpaReviewButuan),
      overrides: overrides,
    );
  });

  testWidgets('report comment', (tester) async {
    await renderScreen(
      tester,
      'gaps/14_report_comment',
      const ReportCommentScreen(commentId: 'comment-1'),
      overrides: overrides,
    );
  });

  testWidgets('class leaderboard', (tester) async {
    await renderScreen(
      tester,
      'gaps/10_leaderboard',
      const LeaderboardScreen(
        quizId: sampleQuizId,
        scope: LeaderboardScope.classScope,
      ),
      overrides: overrides,
    );
  });
}

/// A student with Taglish explanations and evening reminders on.
class _RoutineProfiles extends FakeProfileRepository {
  _RoutineProfiles() : super(FakeConfig.instant);

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() async => OnboardingPrefs(
    consentedAt: DateTime(2026, 11, 19, 9),
    language: LearningLanguage.taglish,
    studyReminders: true,
    reminderTime: ReminderTime.evening,
    frequency: StudyFrequency.weekdays,
  );
}
