/// Arabic display helpers. Weekday index 0 is Sunday, matching [Lecture.day].
const List<String> kDayNames = [
  'الأحد',
  'الاتنين',
  'التلات',
  'الأربع',
  'الخميس',
  'الجمعة',
  'السبت',
];

const List<String> kDayShort = ['أحد', 'تن', 'ثل', 'رب', 'خم', 'جم', 'سب'];

const List<String> kMonthNames = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// Converts a [DateTime] weekday (Monday = 1 ... Sunday = 7) to our 0 = Sunday.
int dayIndex(DateTime d) => d.weekday % 7;

String dayName(int index) => kDayNames[index.clamp(0, 6)];

String two(int v) => v.toString().padLeft(2, '0');

/// 570 -> "9:30 ص".
String timeLabel(int minutesOfDay) {
  final m = minutesOfDay.clamp(0, 1439);
  final h24 = m ~/ 60;
  final min = m % 60;
  final suffix = h24 < 12 ? 'ص' : 'م';
  var h = h24 % 12;
  if (h == 0) h = 12;
  return '$h:${two(min)} $suffix';
}

String dateLabel(DateTime d) =>
    '${dayName(dayIndex(d))} · ${d.day} ${kMonthNames[d.month - 1]}';

String shortDate(DateTime d) => '${d.day} ${kMonthNames[d.month - 1]}';

/// 95 -> "ساعة و35 دقيقة", 45 -> "45 دقيقة", 120 -> "ساعتين".
String minutesLabel(int minutes) {
  if (minutes <= 0) return '0 دقيقة';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  String hours(int n) {
    if (n == 1) return 'ساعة';
    if (n == 2) return 'ساعتين';
    if (n <= 10) return '$n ساعات';
    return '$n ساعة';
  }

  if (h == 0) return '$m دقيقة';
  if (m == 0) return hours(h);
  return '${hours(h)} و$m دقيقة';
}

String timerLabel(Duration d) {
  final total = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${two(total ~/ 60)}:${two(total % 60)}';
}
