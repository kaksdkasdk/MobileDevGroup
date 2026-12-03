import 'task_object.dart';

// Small helpers for showing dates and times, shared by all screens.

const List<String> kWeekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> kWeekdaysLong = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
];
const List<String> kMonthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
const List<String> kMonthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

// When a task starts and ends
DateTime taskStart(TaskObject t) =>
    DateTime(t.year, t.month, t.day, t.hour, t.minute);

DateTime taskEnd(TaskObject t) =>
    taskStart(t).add(Duration(minutes: t.timeAllocated));

// 9:05
String formatTime(DateTime d) =>
    '${d.hour}:${d.minute.toString().padLeft(2, '0')}';

// Thursday, Nov 19
String formatDateLong(DateTime d) =>
    '${kWeekdaysLong[d.weekday - 1]}, ${kMonthsShort[d.month - 1]} ${d.day}';

// Thu, Nov 19, 2026
String formatDateShort(DateTime d) =>
    '${kWeekdaysShort[d.weekday - 1]}, ${kMonthsShort[d.month - 1]} ${d.day}, ${d.year}';

// 1 h 30 min
String formatMinutes(int totalMinutes) {
  final int h = totalMinutes ~/ 60;
  final int m = totalMinutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h $m min';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// "10 min before", "1 hour before", "At start time"
String reminderText(int minutes) {
  if (minutes == 0) return 'At start time';
  if (minutes == 60) return '1 hour before';
  return '$minutes min before';
}
