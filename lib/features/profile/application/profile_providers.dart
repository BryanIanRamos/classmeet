import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/profile.dart';
import '../../../data/models/wallet.dart';
import '../../../data/providers.dart';

/// The signed-in user: the greeting header on the tab roots (8, 92, 93), its
/// avatar and "BSIT 2A · CSU".
final profileProvider = FutureProvider<UserProfile>(
  (ref) => ref.watch(profileRepositoryProvider).fetchProfile(),
);

/// Talon, study-point and XP balances: Home's talon card, Talon credits (14),
/// the explain sheet's "23 left" (91), the Create sheet (119) and Play
/// (122). Invalidate it after spending or earning.
final walletProvider = FutureProvider<Wallet>(
  (ref) => ref.watch(walletRepositoryProvider).fetchWallet(),
);

/// "Good morning" before noon, "Good afternoon" until 6 PM, then
/// "Good evening" (the designs show the evening one).
String greetingFor(DateTime time) => switch (time.hour) {
  < 12 => 'Good morning',
  < 18 => 'Good afternoon',
  _ => 'Good evening',
};
