import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/ranking_privacy_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('133 ranking privacy sheet', (tester) async {
    await renderScreen(
      tester,
      'play/133_ranking_privacy_sheet',
      const QuizResultsScreen(attemptId: 'attempt-1'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        // The design has the nickname chosen; the sample profile holds the
        // display name.
        profileRepositoryProvider.overrideWith((ref) {
          final profile = FakeProfileRepository(FakeConfig.instant);
          unawaited(profile.saveRankingVisibility(RankingVisibility.nickname));
          return profile;
        }),
      ],
      // The user's own row opens the sheet. Opened from here, the page behind
      // it stays at the top, as the frame shows it (the row is below the fold).
      prepare: (tester) async {
        unawaited(
          showRankingPrivacySheet(
            tester.element(find.byType(QuizResultsScreen)),
            quizId: sampleQuizId,
            entry: sampleLeaderboard.last,
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
