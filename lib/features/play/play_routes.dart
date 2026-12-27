import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../data/models/quiz.dart';
import 'application/boss_fight_adventure.dart';
import 'application/semester_rush_controller.dart';
import 'presentation/screens/assigned_quiz_start_screen.dart';
import 'presentation/screens/battle_lobby_screen.dart';
import 'presentation/screens/boss_fight_screen.dart';
import 'presentation/screens/leaderboard_screen.dart';
import 'presentation/screens/mistake_bank_screen.dart';
import 'presentation/screens/mistake_question_screen.dart';
import 'presentation/screens/play_hub_screen.dart';
import 'presentation/screens/question_screen.dart';
import 'presentation/screens/quiz_battle_screen.dart';
import 'presentation/screens/quiz_results_screen.dart';
import 'presentation/screens/quiz_setup_screen.dart';
import 'presentation/screens/report_comment_screen.dart';
import 'presentation/screens/rush_room_screen.dart';
import 'presentation/screens/semester_rush_screen.dart';
import 'presentation/screens/streak_race_screen.dart';
import 'presentation/screens/streak_run_screen.dart';
import 'presentation/screens/summit_climb_preview_screen.dart';
import 'presentation/screens/summit_climb_screen.dart';

/// The game mode of a `?mode=` value; Standard for none or an unknown one.
GameMode _modeNamed(String? name) =>
    GameMode.values.where((m) => m.name == name).firstOrNull ??
    GameMode.standard;

/// The question type of a `?format=` value (D-37); null for none or an
/// unknown one.
QuizFormat? _formatNamed(String? name) =>
    QuizFormat.values.where((f) => f.name == name).firstOrNull;

/// The Play tab (122). Quiz setup, the question run, results and the mistake
/// bank (123–133) are nested under `/play` on the root navigator.
final playBranch = StatefulShellBranch(
  routes: [
    GoRoute(
      path: Routes.play,
      builder: (_, _) => const PlayHubScreen(),
      routes: [
        GoRoute(
          path: 'setup/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => QuizSetupScreen(
            quizId: state.pathParameters['quizId']!,
            mode: _modeNamed(state.uri.queryParameters['mode']),
            format: _formatNamed(state.uri.queryParameters['format']),
          ),
        ),
        GoRoute(
          path: 'run/:attemptId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              QuestionScreen(attemptId: state.pathParameters['attemptId']!),
        ),
        GoRoute(
          path: 'assigned/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              AssignedQuizStartScreen(quizId: state.pathParameters['quizId']!),
        ),
        GoRoute(
          path: 'results/:attemptId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              QuizResultsScreen(attemptId: state.pathParameters['attemptId']!),
        ),
        GoRoute(
          path: 'mistakes',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const MistakeBankScreen(),
          routes: [
            GoRoute(
              path: 'question/:questionId',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => MistakeQuestionScreen(
                questionId: state.pathParameters['questionId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: 'report/:commentId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => ReportCommentScreen(
            commentId: state.pathParameters['commentId']!,
          ),
        ),
        GoRoute(
          path: 'battle/:lobbyId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              BattleLobbyScreen(lobbyId: state.pathParameters['lobbyId']!),
        ),
        GoRoute(
          path: 'streak-run/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              StreakRunScreen(quizId: state.pathParameters['quizId']!),
        ),
        GoRoute(
          path: 'summit-climb/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              SummitClimbScreen(quizId: state.pathParameters['quizId']!),
        ),
        GoRoute(
          path: 'summit-climb-room/:code',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              SummitClimbScreen.room(code: state.pathParameters['code']!),
        ),
        GoRoute(
          path: 'quiz-battle/:code',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              QuizBattleScreen(code: state.pathParameters['code']!),
        ),
        GoRoute(
          path: 'streak-race/:code',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              StreakRaceScreen(code: state.pathParameters['code']!),
        ),
        GoRoute(
          path: 'boss-fight/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => BossFightScreen(
            quizId: state.pathParameters['quizId']!,
            level:
                BossFightLevel.values
                    .where((l) => l.name == state.uri.queryParameters['level'])
                    .firstOrNull ??
                BossFightLevel.normal,
          ),
        ),
        GoRoute(
          path: 'semester-rush/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => SemesterRushScreen(
            setup: RushSetup.fromQuery(
              state.pathParameters['quizId']!,
              state.uri.queryParameters,
            ),
          ),
        ),
        GoRoute(
          path: 'rush-room/:code',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              RushRoomScreen(code: state.pathParameters['code']!),
        ),
        GoRoute(
          path: 'leaderboard/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => LeaderboardScreen(
            quizId: state.pathParameters['quizId']!,
            scope: LeaderboardScreen.scopeOf(
              state.uri.queryParameters['scope'],
            ),
          ),
        ),
        if (kDebugMode)
          GoRoute(
            path: 'summit-climb-preview',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const SummitClimbPreviewScreen(),
          ),
      ],
    ),
  ],
);
