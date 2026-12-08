/// Dates and times as the screens write them, in English: "11:59 PM",
/// "Oct 2", "Fri, Oct 10", "2h ago".
library;

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _fullWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "11:59 PM", "9:05 AM", "12:00 PM" (noon).
String clockTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// "Oct 2".
String monthDay(DateTime t) => '${_months[t.month - 1]} ${t.day}';

/// "Fri, Oct 10".
String weekdayMonthDay(DateTime t) =>
    '${_weekdays[t.weekday - 1]}, ${monthDay(t)}';

/// "Fri".
String weekdayShort(DateTime t) => _weekdays[t.weekday - 1];

/// "Tue, Oct 14, 2026".
String weekdayMonthDayYear(DateTime t) => '${weekdayMonthDay(t)}, ${t.year}';

/// "Friday, October 10".
String fullWeekdayMonthDay(DateTime t) =>
    '${_fullWeekdays[t.weekday - 1]}, ${_fullMonths[t.month - 1]} ${t.day}';

/// "Oct 3–9", or "Nov 27 – Dec 3" across months (AP9).
String dayRangeOf(DateTime start, DateTime end) =>
    start.month == end.month && start.year == end.year
    ? '${monthDay(start)}–${end.day}'
    : '${monthDay(start)} – ${monthDay(end)}';

/// "3h 40m", "2h", "45m" (AP11 study time).
String hoursMinutesOf(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// Whether [a] and [b] fall on the same calendar day.
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Calendar days from [at] to [now]: 0 today, 1 yesterday; negative ahead.
int daysBefore(DateTime at, DateTime now) {
  final day = DateTime(at.year, at.month, at.day);
  final today = DateTime(now.year, now.month, now.day);
  // Rounded, so a daylight-saving change does not shift it.
  return (today.difference(day).inHours / 24).round();
}

/// How long before [now] something was posted: "Just now", "5m ago" and
/// "2h ago" today, "Yesterday", "3 days ago" within the week, then the date
/// ("Oct 2"). A time after [now] reads "Just now".
String agoOf(DateTime at, DateTime now) {
  final days = daysBefore(at, now);
  if (days <= 0) {
    final since = now.difference(at);
    if (since.inMinutes < 1) return 'Just now';
    if (since.inHours < 1) return '${since.inMinutes}m ago';
    return '${since.inHours}h ago';
  }
  if (days == 1) return 'Yesterday';
  if (days < 7) return '$days days ago';
  return monthDay(at);
}

/// Calendar days from [now] to [at]: 0 today, 1 tomorrow; negative before.
int daysUntil(DateTime at, DateTime now) => -daysBefore(at, now);

/// How far ahead [at] is: "today", "tomorrow", "in 9 days" (AP6). A day
/// already gone reads "today" too.
String inDaysOf(DateTime at, DateTime now) {
  final days = daysUntil(at, now);
  if (days <= 0) return 'today';
  if (days == 1) return 'tomorrow';
  return 'in $days days';
}
