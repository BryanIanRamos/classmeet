import 'semester_rush_rules.dart';

/// A zone of the board: six spaces around a part of campus. When the quiz
/// has several categories, each zone asks from one of them ([category]);
/// otherwise every zone shares the whole quiz.
final class RushZone {
  const RushZone({required this.name, this.category});

  /// The campus area ("Library"), or the category when the zone has one.
  final String name;

  /// The question category the zone asks from; null: any question.
  final String? category;
}

/// The Semester Rush board (D-34): a loop of 24 spaces in 4 zones of 6,
/// starting on Enrollment. Moving forward past the last space goes on from
/// Enrollment.
final class RushBoard {
  RushBoard({List<String> categories = const []})
    : zones = _zonesOf(categories);

  /// The spaces in order, from Enrollment.
  static const spaces = [
    // Library
    RushSpace.enrollment,
    RushSpace.study,
    RushSpace.popQuiz,
    RushSpace.study,
    RushSpace.examHall,
    RushSpace.event,
    // Science lab
    RushSpace.study,
    RushSpace.duel,
    RushSpace.study,
    RushSpace.groupStudy,
    RushSpace.examHall,
    RushSpace.shortcut,
    // Gym
    RushSpace.canteen,
    RushSpace.study,
    RushSpace.popQuiz,
    RushSpace.study,
    RushSpace.examHall,
    RushSpace.event,
    // Quad
    RushSpace.study,
    RushSpace.duel,
    RushSpace.groupStudy,
    RushSpace.study,
    RushSpace.examHall,
    RushSpace.study,
  ];

  static int get length => spaces.length;

  /// Spaces in each zone.
  static const zoneLength = 6;

  /// The campus areas, in board order.
  static const areas = ['Library', 'Science Lab', 'Gym', 'Quad'];

  /// Where Enrollment and the Canteen are.
  static const enrollmentIndex = 0;
  static final canteenIndex = spaces.indexOf(RushSpace.canteen);

  final List<RushZone> zones;

  /// Each zone asks from one of [categories] when there are at least two
  /// (in order, repeating when fewer than four); otherwise from the whole
  /// quiz, named after its campus area.
  static List<RushZone> _zonesOf(List<String> categories) {
    final distinct = categories.toSet().toList();
    return [
      for (var z = 0; z < areas.length; z++)
        distinct.length < 2
            ? RushZone(name: areas[z])
            : RushZone(
                name: distinct[z % distinct.length],
                category: distinct[z % distinct.length],
              ),
    ];
  }

  static RushSpace spaceAt(int index) => spaces[index % length];

  /// The zone [index] is in.
  RushZone zoneAt(int index) => zones[(index % length) ~/ zoneLength];

  /// Where [steps] forward from [from] ends (negative steps go back).
  static int advance(int from, int steps) => (from + steps) % length;

  /// The spaces passed by moving [steps] forward from [from], the last one
  /// (where the move stops) included.
  static List<int> path(int from, int steps) => [
    for (var s = 1; s <= steps; s++) advance(from, s),
  ];

  /// The first Exam Hall ahead of [from] (not [from] itself).
  static int nextExamHall(int from) {
    for (var s = 1; s <= length; s++) {
      final at = advance(from, s);
      if (spaceAt(at) == RushSpace.examHall) return at;
    }
    return from;
  }
}
