import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../data/models/create.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';

/// "Continue creating" (121): the unfinished drafts, in the repository's
/// order. Auto-disposed, so leaving the Create screen drops them and the next
/// visit loads them again.
final draftsProvider = FutureProvider.autoDispose<List<Draft>>(
  (ref) => ref.watch(createRepositoryProvider).fetchDrafts(),
);

/// Reloads what the Create screen shows: the talon balance in its pill and the
/// drafts. The screen calls it when the user returns from a page it opened (a
/// quiz spends talons, a draft can be finished) and on pull to refresh:
///
/// ```dart
/// invalidateCreate(ref.invalidate);
/// ```
void invalidateCreate(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(walletProvider);
  invalidate(draftsProvider);
}
