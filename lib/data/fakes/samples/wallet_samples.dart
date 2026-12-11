import '../../models/streak.dart';
import '../../models/wallet.dart';
import '../../models/wallet_offers.dart';

/// Talons 24 (INC-5: 119/121/122 show 24), study points 300 (122).
/// XP is not designed. // sample
const sampleWallet = Wallet(talons: 24, studyPoints: 300, xp: 120);

/// "Your next reward" on frame 14: +16 talons at 171/300.
const sampleRewardProgress = RewardProgress(
  nextRewardTalons: 16,
  done: 171,
  total: 300,
);

/// AH4's talon history, dated from [now]: two entries today, one yesterday,
/// one three days ago. // sample
List<TalonEntry> sampleTalonHistory(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    TalonEntry(amount: 5, source: 'Daily General Knowledge Quiz', at: today),
    TalonEntry(
      amount: -2,
      source: 'AI quiz · Week 2: Number Systems',
      at: today,
    ),
    TalonEntry(
      amount: 5,
      source: 'Study streak reward',
      at: today.subtract(const Duration(hours: 12)),
    ),
    TalonEntry(
      amount: 2,
      source: 'Weekly survey',
      at: today.subtract(const Duration(days: 3)),
    ),
  ];
}

/// Frame 8: 6 days, 1 streak freeze left.
const sampleStreak = Streak(days: 6, freezesLeft: 1);

/// [sampleStreak] with its study days: the 6 days up to [now], today
/// included (SS1 draws Monday to Saturday studied, today Saturday). // sample
Streak sampleStreakAt(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return sampleStreak.copyWith(
    studiedDays: [
      for (var i = sampleStreak.days - 1; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ],
  );
}

/// PP2's invite reward and packs, PP3's plans. The design prices only the
/// monthly plan; the exam season pass is assumed at PHP 249 for 3 months
/// (INC-100). // sample
const sampleWalletOffers = WalletOffers(
  inviteStudyPoints: 50,
  packs: [
    TalonPack(id: 'pack-20', talons: 20, pricePhp: 49),
    TalonPack(id: 'pack-50', talons: 50, pricePhp: 99),
    TalonPack(id: 'pack-120', talons: 120, pricePhp: 199),
  ],
  plans: [
    PremiumPlan(id: 'plan-monthly', label: 'Monthly', pricePhp: 99, months: 1),
    PremiumPlan(
      id: 'plan-exam-season',
      label: 'Exam season pass (3 months)',
      pricePhp: 249,
      months: 3,
    ),
  ],
);
