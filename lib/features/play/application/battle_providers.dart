import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/groups.dart';
import '../../../data/providers.dart';

/// A quiz battle lobby (CF13), by id.
final battleLobbyProvider = FutureProvider.autoDispose
    .family<BattleLobby, String>(
      (ref, lobbyId) =>
          ref.watch(groupRepositoryProvider).fetchBattleLobby(lobbyId),
    );
