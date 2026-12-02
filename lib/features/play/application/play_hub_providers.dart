import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../data/models/quiz.dart';
import '../../profile/application/profile_providers.dart';
import 'play_providers.dart';

/// Reloads what the Play hub (122) shows: the two balances, the login-reward
/// week, the continue banner's quiz and "My quizzes". The screen calls it
/// when the user returns from a page it opened (a finished quiz moves the
/// points and the best score, a generated one joins the list) and on pull to
/// refresh:
///
/// ```dart
/// invalidatePlayHub(ref.invalidate);
/// ```
void invalidatePlayHub(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(walletProvider);
  invalidate(loginRewardsProvider);
  invalidate(continueQuizProvider);
  invalidate(myQuizzesProvider);
}

/// The quiz the hub's game-mode cards play: the one the banner offers to
/// continue, else the newest of "My quizzes" (the list comes newest first).
/// Null when the user has no quiz yet.
///
/// The design only says "Choose your game mode"; it never says for which
/// quiz. Pairing the cards with the banner keeps the page coherent: "Continue
/// your quiz: X", and a mode card plays X in that mode.
Quiz? playHubQuiz(Quiz? continueQuiz, List<Quiz> quizzes) =>
    continueQuiz ?? quizzes.firstOrNull;
