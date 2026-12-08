import 'package:classmeet/core/format/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clock times', () {
    expect(clockTime(DateTime(2026, 12, 8, 23, 59)), '11:59 PM');
    expect(clockTime(DateTime(2026, 12, 8, 9, 5)), '9:05 AM');
    expect(clockTime(DateTime(2026, 12, 8, 12)), '12:00 PM');
    expect(clockTime(DateTime(2026, 12, 8)), '12:00 AM');
  });

  test('dates', () {
    expect(monthDay(DateTime(2026, 10, 2)), 'Oct 2');
    expect(weekdayMonthDay(DateTime(2026, 10, 9)), 'Fri, Oct 9');
    expect(weekdayMonthDay(DateTime(2026, 12, 13)), 'Sun, Dec 13');
    expect(sameDay(DateTime(2026, 12, 8, 1), DateTime(2026, 12, 8, 23)), true);
    expect(sameDay(DateTime(2026, 12, 8), DateTime(2026, 12, 9)), false);
  });

  test('how long ago', () {
    final now = DateTime(2026, 12, 8, 15, 30);
    expect(agoOf(now, now), 'Just now');
    expect(agoOf(now.add(const Duration(hours: 1)), now), 'Just now');
    expect(agoOf(now.subtract(const Duration(minutes: 5)), now), '5m ago');
    expect(agoOf(now.subtract(const Duration(hours: 2)), now), '2h ago');
    expect(agoOf(DateTime(2026, 12, 8, 0, 10), now), '15h ago');
    expect(agoOf(DateTime(2026, 12, 7, 23), now), 'Yesterday');
    expect(agoOf(DateTime(2026, 12, 5), now), '3 days ago');
    expect(agoOf(DateTime(2026, 11, 30), now), 'Nov 30');
    expect(daysBefore(DateTime(2026, 12, 10), now), -2);
  });
}
