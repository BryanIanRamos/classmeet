import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/offline_pack.dart';
import '../../../data/models/onboarding_prefs.dart';
import '../../../data/models/profile.dart';
import '../../../data/models/quest.dart';
import '../../../data/models/wallet.dart';
import '../../../data/models/wallet_offers.dart';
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

/// What the profile page (PP1) shows: the user, their numbers and badges,
/// how many friends they have, their handle ("@bryan") and their balances.
typedef ProfilePage = ({
  UserProfile user,
  ProfileSummary summary,
  int friends,
  String handle,
  Wallet wallet,
});

/// Loads [ProfilePage] in one go, so the page has one loading and one error
/// state. [Future.wait] handles every call's error and throws the first.
final profilePageProvider = FutureProvider.autoDispose<ProfilePage>((
  ref,
) async {
  final profiles = ref.watch(profileRepositoryProvider);
  final friends = ref.watch(friendsRepositoryProvider);
  final results = await Future.wait<Object>([
    profiles.fetchProfile(),
    profiles.fetchProfileSummary(),
    friends.fetchFriends(),
    friends.fetchFriendCode(),
    ref.watch(walletRepositoryProvider).fetchWallet(),
  ]);
  return (
    user: results[0] as UserProfile,
    summary: results[1] as ProfileSummary,
    friends: (results[2] as List).length,
    handle: results[3] as String,
    wallet: results[4] as Wallet,
  );
});

/// Every badge of the student, earned or not (Badges, GAP-73).
final profileBadgesProvider = FutureProvider.autoDispose<List<ProfileBadge>>(
  (ref) async =>
      (await ref.watch(profileRepositoryProvider).fetchProfileSummary()).badges,
);

/// What the settings rows (PP4) say: the signed-in email, the explanation
/// language and reminders, and the downloads' size and network.
typedef SettingsPage = ({
  UserProfile user,
  OnboardingPrefs prefs,
  StorageUsage storage,
  DownloadSettings downloads,
});

/// Loads [SettingsPage] in one go (see [profilePageProvider]).
final settingsPageProvider = FutureProvider.autoDispose<SettingsPage>((
  ref,
) async {
  final profiles = ref.watch(profileRepositoryProvider);
  final downloads = ref.watch(downloadRepositoryProvider);
  final results = await Future.wait<Object>([
    profiles.fetchProfile(),
    profiles.fetchOnboardingPrefs(),
    downloads.fetchStorageUsage(),
    downloads.fetchSettings(),
  ]);
  return (
    user: results[0] as UserProfile,
    prefs: results[1] as OnboardingPrefs,
    storage: results[2] as StorageUsage,
    downloads: results[3] as DownloadSettings,
  );
});

/// What the wallet (PP2) shows: the balances, the quests that earn study
/// points and the invite reward and packs.
typedef WalletPage = ({Wallet wallet, List<Quest> quests, WalletOffers offers});

/// Loads [WalletPage] in one go (see [profilePageProvider]).
final walletPageProvider = FutureProvider.autoDispose<WalletPage>((ref) async {
  final wallet = ref.watch(walletRepositoryProvider);
  final results = await Future.wait<Object>([
    wallet.fetchWallet(),
    ref.watch(questRepositoryProvider).fetchQuests(),
    wallet.fetchWalletOffers(),
  ]);
  return (
    wallet: results[0] as Wallet,
    quests: results[1] as List<Quest>,
    offers: results[2] as WalletOffers,
  );
});

/// The invite reward, packs and Premium plans (PP2, PP3).
final walletOffersProvider = FutureProvider.autoDispose<WalletOffers>(
  (ref) => ref.watch(walletRepositoryProvider).fetchWalletOffers(),
);
