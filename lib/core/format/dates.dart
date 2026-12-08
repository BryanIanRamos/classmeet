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
