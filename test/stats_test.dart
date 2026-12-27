import 'package:flutter_test/flutter_test.dart';
import 'package:mzakerty/logic/stats.dart';
import 'package:mzakerty/models.dart';

StudySession session(DateTime at, int minutes, [String? subject]) =>
    StudySession(
      id: 's-${at.microsecondsSinceEpoch}',
      minutes: minutes,
      endedAt: at,
      subjectId: subject,
    );

void main() {
  final now = DateTime(2026, 12, 24, 18, 30); // Thursday

  test('counts minutes studied today only', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 24, 9), 30, 'a'),
      session(DateTime(2026, 12, 24, 12), 15, 'b'),
      session(DateTime(2026, 12, 23, 12), 60, 'a'),
    ], now);
    expect(stats.minutesToday, 45);
  });

  test('week starts on Sunday and sums only this week', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 20, 10), 10, 'a'), // Sunday, this week
      session(DateTime(2026, 12, 23, 10), 20, 'a'),
      session(DateTime(2026, 12, 24, 10), 30, 'a'),
      session(DateTime(2026, 12, 19, 10), 40, 'a'), // last week
    ], now);
    expect(StudyStats.weekStart(now), DateTime(2026, 12, 20));
    expect(stats.minutesThisWeek, 60);
  });

  test('bar chart has seven days, Sunday first', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 20, 10), 10, 'a'),
      session(DateTime(2026, 12, 24, 10), 30, 'a'),
    ], now);
    expect(stats.weekBars, [10, 0, 0, 0, 30, 0, 0]);
  });

  test('streak counts consecutive study days', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 24, 9), 10, 'a'),
      session(DateTime(2026, 12, 23, 9), 10, 'a'),
      session(DateTime(2026, 12, 22, 9), 10, 'a'),
      session(DateTime(2026, 12, 20, 9), 10, 'a'),
    ], now);
    expect(stats.streakDays, 3);
  });

  test('a day without study yet does not break the streak', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 23, 9), 10, 'a'),
      session(DateTime(2026, 12, 22, 9), 10, 'a'),
    ], now);
    expect(stats.streakDays, 2);
  });

  test('minutes are grouped per subject', () {
    final stats = StudyStats([
      session(DateTime(2026, 12, 24, 9), 20, 'a'),
      session(DateTime(2026, 12, 24, 10), 25, 'a'),
      session(DateTime(2026, 12, 24, 11), 5, null),
    ], now);
    expect(stats.minutesPerSubject, {'a': 45, '': 5});
  });

  test('progress counts finished topics', () {
    final data = AppData(
      subjects: [Subject(id: 'a', name: 'تحليل')],
      topics: [
        Topic(id: 't1', subjectId: 'a', title: 'نقطة', done: true),
        Topic(id: 't2', subjectId: 'a', title: 'نقطة'),
      ],
    );
    final info = ProgressInfo.forSubject(data, 'a');
    expect(info.done, 1);
    expect(info.total, 2);
    expect(info.percent, 50);
    expect(ProgressInfo.overall(data).percent, 50);
  });
}
