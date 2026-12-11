import '../models/streak.dart';
import '../models/wallet.dart';
import '../models/wallet_offers.dart';

/// Talons, study points, XP and the streak (8, 14, 122). AI actions spend
/// talons through [spendTalons] (91, 116); every talon added or used is in
/// [fetchTalonHistory] (AH4). Talons are paid only (D-33): a pack or Premium
/// adds them, never a game or a quest. The design's "Your next reward"
/// progress toward free talons (14) is gone with them.
abstract interface class WalletRepository {
  Future<Wallet> fetchWallet();

  Future<Streak> fetchStreak();

  /// Takes [amount] talons and returns the new balance. Throws a
  /// `RepositoryException` when the balance is too low (GAP-20).
  Future<Wallet> spendTalons(int amount, {required String reason});

  /// Adds talons, study points or XP and returns the new balance. Talons are
  /// recorded with [reason] (what earned them).
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  });

  /// The talons earned and used, newest first (AH4).
  Future<List<TalonEntry>> fetchTalonHistory();

  /// The invite reward, Talon packs and Premium plans (PP2, PP3).
  Future<WalletOffers> fetchWalletOffers();
}
