/// The user's balances: talon credits, study points and XP (8, 14, 122, 132).
final class Wallet {
  const Wallet({this.talons = 0, this.studyPoints = 0, this.xp = 0});

  final int talons;
  final int studyPoints;
  final int xp;

  Wallet copyWith({int? talons, int? studyPoints, int? xp}) {
    return Wallet(
      talons: talons ?? this.talons,
      studyPoints: studyPoints ?? this.studyPoints,
      xp: xp ?? this.xp,
    );
  }
}

/// One change of the talon balance (AH4): [amount] earned (positive) or used
/// (negative), what for ([source], "Daily General Knowledge Quiz"), and when.
final class TalonEntry {
  const TalonEntry({
    required this.amount,
    required this.source,
    required this.at,
  });

  final int amount;
  final String source;
  final DateTime at;

  bool get earned => amount > 0;

  TalonEntry copyWith({int? amount, String? source, DateTime? at}) {
    return TalonEntry(
      amount: amount ?? this.amount,
      source: source ?? this.source,
      at: at ?? this.at,
    );
  }
}
