import 'package:classmeet/data/models/streak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Streak', () {
    const s = Streak(days: 6, freezesLeft: 1);
    final k = s.copyWith();
    expect([k.days, k.freezesLeft], [6, 1]);
    final c = s.copyWith(days: 7);
    expect([c.days, c.freezesLeft], [7, 1]);
    expect(const Streak(days: 1).freezesLeft, 0);
    expect(const Streak(days: 1).studiedDays, isEmpty);
  });

  test('studiedOn matches the calendar day, whatever the time', () {
    final s = Streak(days: 2, studiedDays: [DateTime(2026, 11, 27)]);
    expect(s.studiedOn(DateTime(2026, 11, 27, 23, 59)), isTrue);
    expect(s.studiedOn(DateTime(2026, 11, 28)), isFalse);
    final moved = s.copyWith(studiedDays: [DateTime(2026, 11, 28)]);
    expect((moved.days, moved.studiedOn(DateTime(2026, 11, 28))), (2, true));
  });
}
