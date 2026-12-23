/// A Talon pack on sale (PP2 "Buy credits"): "20 Talons · PHP 49".
final class TalonPack {
  const TalonPack({
    required this.id,
    required this.talons,
    required this.pricePhp,
  });

  final String id;
  final int talons;
  final int pricePhp;

  TalonPack copyWith({String? id, int? talons, int? pricePhp}) {
    return TalonPack(
      id: id ?? this.id,
      talons: talons ?? this.talons,
      pricePhp: pricePhp ?? this.pricePhp,
    );
  }
}

/// A way to pay for Premium (PP3's chips): monthly, or the exam season pass.
final class PremiumPlan {
  const PremiumPlan({
    required this.id,
    required this.label,
    required this.pricePhp,
    required this.months,
  });

  final String id;

  /// "Monthly", "Exam season pass (3 months)".
  final String label;
  final int pricePhp;
  final int months;

  PremiumPlan copyWith({
    String? id,
    String? label,
    int? pricePhp,
    int? months,
  }) {
    return PremiumPlan(
      id: id ?? this.id,
      label: label ?? this.label,
      pricePhp: pricePhp ?? this.pricePhp,
      months: months ?? this.months,
    );
  }
}

/// What the wallet (PP2) and Premium (PP3) offer besides the quests: the
/// study points for inviting a classmate (never Talons: those are paid only,
/// D-33), the packs on sale and the Premium plans.
/// Sample data only: nothing is paid in the app yet.
final class WalletOffers {
  const WalletOffers({
    this.inviteStudyPoints = 0,
    this.packs = const [],
    this.plans = const [],
  });

  /// "+50 study points when they join"; 0 when inviting earns nothing.
  final int inviteStudyPoints;
  final List<TalonPack> packs;
  final List<PremiumPlan> plans;

  WalletOffers copyWith({
    int? inviteStudyPoints,
    List<TalonPack>? packs,
    List<PremiumPlan>? plans,
  }) {
    return WalletOffers(
      inviteStudyPoints: inviteStudyPoints ?? this.inviteStudyPoints,
      packs: packs ?? this.packs,
      plans: plans ?? this.plans,
    );
  }
}
