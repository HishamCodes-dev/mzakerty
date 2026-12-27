import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mzakerty/data/backup.dart';
import 'package:mzakerty/models.dart';

AppData sample() => AppData(
  subjects: [Subject(id: 's1', name: 'شبكات')],
  lectures: [
    Lecture(
      id: 'l1',
      subjectId: 's1',
      day: 2,
      startMin: 600,
      endMin: 690,
      hall: 'قاعة 3',
      note: 'معاك',
    ),
  ],
  topics: [Topic(id: 't1', subjectId: 's1', title: 'الفصل الأول', done: true)],
  tasks: [
    Task(id: 'k1', title: 'حل شيت', dueDate: DateTime(2026, 12, 24)),
  ],
  sessions: [
    StudySession(
      id: 'x1',
      minutes: 25,
      endedAt: DateTime(2026, 12, 24, 9),
      subjectId: 's1',
    ),
  ],
);

void main() {
  test('export and import round-trips everything', () {
    final data = sample();
    final raw = BackupService.encode(data, DateTime(2026, 12, 24, 20));
    final restored = BackupService.decode(raw);
    expect(restored.subjects.single.name, 'شبكات');
    expect(restored.lectures.single.hall, 'قاعة 3');
    expect(restored.lectures.single.day, 2);
    expect(restored.topics.single.done, isTrue);
    expect(restored.tasks.single.title, 'حل شيت');
    expect(restored.sessions.single.minutes, 25);
    expect(restored.sessions.single.subjectId, 's1');
  });

  test('preview describes the file contents', () {
    final raw = BackupService.encode(sample(), DateTime(2026, 12, 24, 20));
    final preview = BackupService.preview(raw);
    expect(preview.subjects, 1);
    expect(preview.lectures, 1);
    expect(preview.topics, 1);
    expect(preview.tasks, 1);
    expect(preview.sessions, 1);
    expect(preview.exportedAt, DateTime(2026, 12, 24, 20));
    expect(preview.summary.contains('المحاضرات: 1'), isTrue);
  });

  test('rejects something that is not a backup', () {
    expect(
      () => BackupService.preview('hello'),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => BackupService.preview(jsonEncode({'app': 'other'})),
      throwsA(isA<BackupException>()),
    );
  });

  test('rejects a file from a newer version', () {
    final raw = jsonEncode({
      'app': 'mzakerty',
      'schemaVersion': BackupService.version + 1,
      'data': <String, dynamic>{},
    });
    expect(
      () => BackupService.decode(raw),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'message',
          contains('أحدث'),
        ),
      ),
    );
  });

  test('file name carries the export date', () {
    expect(
      BackupService.suggestedFileName(DateTime(2026, 1, 5)),
      'mzakerty-backup-2026-01-05.json',
    );
  });
}
