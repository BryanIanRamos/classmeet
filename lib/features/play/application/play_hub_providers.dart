import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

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
