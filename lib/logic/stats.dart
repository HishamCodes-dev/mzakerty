import '../models.dart';

/// All study statistics, computed from the session list and a "now".
class StudyStats {
  const StudyStats(this.sessions, this.now);

  final List<StudySession> sessions;
  final DateTime now;

  static DateTime dayStart(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Sunday-first start of the week containing [t].
  static DateTime weekStart(DateTime t) =>
      dayStart(t).subtract(Duration(days: t.weekday % 7));

  int get minutesToday => _sumWhere((s) => _sameDay(s.endedAt, now));

  int get minutesThisWeek {
    final start = weekStart(now);
    return _sumWhere((s) => !s.endedAt.isBefore(start));
  }

  /// Consecutive days with at least one finished session. A day with no study
  /// yet does not break the streak until it is over.
  int get streakDays {
    final days = <String>{
      for (final s in sessions) _key(s.endedAt),
    };
    if (days.isEmpty) return 0;
    var cursor = dayStart(now);
    if (!days.contains(_key(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (days.contains(_key(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Minutes for each day of the current week, Sunday first.
  List<int> get weekBars {
    final start = weekStart(now);
    final bars = List<int>.filled(7, 0);
    for (final s in sessions) {
      final diff = dayStart(s.endedAt).difference(start).inDays;
      if (diff >= 0 && diff < 7) bars[diff] += s.minutes;
    }
    return bars;
  }

  Map<String, int> get minutesPerSubject {
    final out = <String, int>{};
    for (final s in sessions) {
      final key = s.subjectId ?? '';
      out[key] = (out[key] ?? 0) + s.minutes;
    }
    return out;
  }

  int get totalMinutes => sessions.fold(0, (a, s) => a + s.minutes);

  int _sumWhere(bool Function(StudySession) test) =>
      sessions.where(test).fold(0, (a, s) => a + s.minutes);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';
}

class ProgressInfo {
  const ProgressInfo({required this.done, required this.total});

  final int done;
  final int total;

  double get ratio => total == 0 ? 0 : done / total;
  int get percent => (ratio * 100).round();

  static ProgressInfo forSubject(AppData data, String subjectId) {
    final topics = data.topics.where((t) => t.subjectId == subjectId).toList();
    return ProgressInfo(
      done: topics.where((t) => t.done).length,
      total: topics.length,
    );
  }

  static ProgressInfo overall(AppData data) => ProgressInfo(
    done: data.topics.where((t) => t.done).length,
    total: data.topics.length,
  );
}
