import '../format.dart';
import '../models.dart';

/// Finds the next lecture from [now] onwards (wrapping into next week).
class NextLecture {
  const NextLecture(this.lecture, this.daysAhead);

  final Lecture lecture;
  final int daysAhead;

  static NextLecture? find(AppData data, DateTime now) {
    if (data.lectures.isEmpty) return null;
    final today = dayIndex(now);
    final nowMinutes = now.hour * 60 + now.minute;
    NextLecture? best;
    for (final lecture in data.lectures) {
      var delta = (lecture.day - today) % 7;
      if (delta < 0) delta += 7;
      if (delta == 0 && lecture.startMin <= nowMinutes) delta = 7;
      if (best == null ||
          delta < best.daysAhead ||
          (delta == best.daysAhead && lecture.startMin < best.lecture.startMin)) {
        best = NextLecture(lecture, delta);
      }
    }
    return best;
  }
}
