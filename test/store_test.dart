import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mzakerty/clock.dart';
import 'package:mzakerty/data/storage.dart';
import 'package:mzakerty/data/store.dart';
import 'package:mzakerty/models.dart';

void main() {
  late MemoryStorage storage;
  late AppStore store;

  setUp(() async {
    storage = MemoryStorage();
    store = AppStore(
      storage: storage,
      clock: FixedClock(DateTime(2026, 12, 24, 10)),
    );
    await store.load();
  });

  test('a deleted task can be brought back where it was', () async {
    final first = await store.saveTask(
      Task(id: 'a', title: 'أول مهمة', dueDate: DateTime(2026, 12, 24)),
    );
    await store.saveTask(
      Task(id: 'b', title: 'تاني مهمة', dueDate: DateTime(2026, 12, 24)),
    );
    await store.saveTask(
      Task(id: 'c', title: 'تالت مهمة', dueDate: DateTime(2026, 12, 24)),
    );

    final removed = store.removeTask(first.id);
    expect(store.data.tasks.map((t) => t.id), ['b', 'c']);

    store.restoreTask(removed.task, removed.index);
    expect(store.data.tasks.map((t) => t.id), ['a', 'b', 'c']);
  });

  test('a deleted lecture can be brought back', () async {
    final subject = store.findOrCreateSubject('فيزياء');
    await store.saveLecture(
      Lecture(
        id: 'l1',
        subjectId: subject,
        day: 1,
        startMin: 540,
        endMin: 630,
      ),
    );
    await store.saveLecture(
      Lecture(id: 'l2', subjectId: subject, day: 3, startMin: 600, endMin: 660),
    );

    final removed = store.removeLecture('l1');
    expect(store.data.lectures.single.id, 'l2');
    store.restoreLecture(removed.lecture, removed.index);
    expect(store.data.lectures.map((l) => l.id), ['l1', 'l2']);
  });

  test('saving writes a JSON document that loads back', () async {
    final subject = store.findOrCreateSubject('كيميا');
    await store.saveLecture(
      Lecture(id: 'l1', subjectId: subject, day: 0, startMin: 480, endMin: 540),
    );
    await store.addSession(minutes: 25, subjectId: subject);

    final reloaded = AppStore(storage: storage);
    await reloaded.load();
    expect(reloaded.data.lectures.single.subjectId, subject);
    expect(reloaded.data.subjects.single.name, 'كيميا');
    expect(reloaded.data.sessions.single.minutes, 25);
    expect(jsonDecode(storage.value!), isA<Map<String, dynamic>>());
  });

  test('clear all keeps settings but drops the content', () async {
    final subject = store.findOrCreateSubject('رياضة');
    await store.saveTopic(
      Topic(id: 't1', subjectId: subject, title: 'نقطة'),
    );
    await store.updateSettings((s) => s.leadMinutes = 30);
    await store.clearAll();
    expect(store.data.topics, isEmpty);
    expect(store.data.subjects, isEmpty);
    expect(store.data.settings.leadMinutes, 30);
  });

  test('the same subject name is never duplicated', () {
    final a = store.findOrCreateSubject('تحليل');
    final b = store.findOrCreateSubject(' تحليل ');
    expect(a, b);
    expect(store.data.subjects.length, 1);
  });
}
