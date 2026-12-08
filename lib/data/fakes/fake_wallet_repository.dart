import '../models/streak.dart';
import '../models/wallet.dart';
import '../models/wallet_offers.dart';
import '../repositories/repository_exception.dart';
import '../repositories/wallet_repository.dart';
import 'fake_config.dart';
import 'samples/wallet_samples.dart';

/// In-memory [WalletRepository]. The balance changes with [spendTalons] and
/// [earn], and each talon change is added to the history (AH4's sample
/// entries first). It is not linked to the quest fake, so claiming a quest
/// does not change this balance.
class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository(this._config, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final FakeConfig _config;
  final DateTime Function() _clock;
  Wallet _wallet = sampleWallet;

  /// What earned or used talons since the start, newest last.
  late final _history = sampleTalonHistory(_clock()).reversed.toList();

  /// Talons recorded when [earn] names no reason.
  static const earnedReason = 'Talons earned';

  @override
  Future<Wallet> fetchWallet() => _config.answer('fetchWallet', () => _wallet);

  @override
  Future<RewardProgress> fetchRewardProgress() =>
      _config.answer('fetchRewardProgress', () => sampleRewardProgress);

  @override
  Future<Streak> fetchStreak() =>
      _config.answer('fetchStreak', () => sampleStreakAt(_clock()));

  @override
  Future<Wallet> spendTalons(int amount, {required String reason}) =>
      _config.answer('spendTalons', () {
        if (amount <= 0) {
          throw const RepositoryException('Amount must be positive');
        }
        if (amount > _wallet.talons) {
          throw RepositoryException(
            'Not enough talons ($amount needed, ${_wallet.talons} left)',
          );
        }
        _history.add(TalonEntry(amount: -amount, source: reason, at: _clock()));
        return _wallet = _wallet.copyWith(talons: _wallet.talons - amount);
      });

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) => _config.answer('earn', () {
    if (talons < 0 || studyPoints < 0 || xp < 0) {
      throw const RepositoryException('Earned amounts cannot be negative');
    }
    if (talons > 0) {
      _history.add(
        TalonEntry(
          amount: talons,
          source: reason ?? earnedReason,
          at: _clock(),
        ),
      );
    }
    return _wallet = _wallet.copyWith(
      talons: _wallet.talons + talons,
      studyPoints: _wallet.studyPoints + studyPoints,
      xp: _wallet.xp + xp,
    );
  });

  @override
  Future<List<TalonEntry>> fetchTalonHistory() => _config.answer(
    'fetchTalonHistory',
    () => List.unmodifiable(_history.reversed),
    empty: () => const [],
  );

  @override
  Future<WalletOffers> fetchWalletOffers() => _config.answer(
    'fetchWalletOffers',
    () => sampleWalletOffers,
    empty: () => const WalletOffers(),
  );
}
