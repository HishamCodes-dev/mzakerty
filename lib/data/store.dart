import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../clock.dart';
import '../models.dart';
import 'storage.dart';

/// Holds the whole app state, persists it as one JSON document, and offers
/// undo-friendly deletes (each delete returns what it removed and where).
class AppStore extends ChangeNotifier {
  AppStore({required this.storage, this.clock = const SystemClock()});

  final DataStorage storage;
  final Clock clock;

  AppData data = AppData();
  bool ready = false;
  int _seq = 0;

  Future<void> load() async {
    final raw = await storage.read();
    if (raw != null && raw.isNotEmpty) {
      try {
        data = AppData.fromJson(
          (jsonDecode(raw) as Map).cast<String, dynamic>(),
        );
      } catch (_) {
        data = AppData();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    await storage.write(jsonEncode(data.toJson()));
  }

  String _newId(String prefix) {
    _seq++;
    return '$prefix-${clock.now().microsecondsSinceEpoch}-$_seq';
  }

  String findOrCreateSubject(String name) {
    final clean = name.trim();
    for (final s in data.subjects) {
      if (s.name.trim() == clean) return s.id;
    }
    final subject = Subject(id: _newId('sub'), name: clean);
    data.subjects.add(subject);
    return subject.id;
  }

  Subject? subjectById(String? id) => data.subjectById(id);

  // ---- lectures -----------------------------------------------------------

  Future<Lecture> saveLecture(Lecture lecture) async {
    final index = data.lectures.indexWhere((l) => l.id == lecture.id);
    if (index >= 0) {
      data.lectures[index] = lecture;
    } else {
      data.lectures.add(lecture);
    }
    await _save();
    return lecture;
  }

  Lecture newLectureDraft() => Lecture(
    id: _newId('lec'),
    subjectId: data.subjects.isEmpty ? '' : data.subjects.first.id,
    day: 0,
    startMin: 9 * 60,
    endMin: 10 * 60,
  );

  ({Lecture lecture, int index}) removeLecture(String id) {
    final index = data.lectures.indexWhere((l) => l.id == id);
    final lecture = data.lectures.removeAt(index);
    _save();
    return (lecture: lecture, index: index);
  }

  void restoreLecture(Lecture lecture, int index) {
    final at = index.clamp(0, data.lectures.length);
    data.lectures.insert(at, lecture);
    _save();
  }

  // ---- tasks --------------------------------------------------------------

  Future<Task> saveTask(Task task) async {
    final index = data.tasks.indexWhere((t) => t.id == task.id);
    if (index >= 0) {
      data.tasks[index] = task;
    } else {
      data.tasks.add(task);
    }
    await _save();
    return task;
  }

  Task newTaskDraft(DateTime day) =>
      Task(id: _newId('task'), title: '', dueDate: day);

  Future<void> setTaskDone(String id, bool done) async {
    for (final t in data.tasks) {
      if (t.id == id) t.done = done;
    }
    await _save();
  }

  ({Task task, int index}) removeTask(String id) {
    final index = data.tasks.indexWhere((t) => t.id == id);
    final task = data.tasks.removeAt(index);
    _save();
    return (task: task, index: index);
  }

  void restoreTask(Task task, int index) {
    final at = index.clamp(0, data.tasks.length);
    data.tasks.insert(at, task);
    _save();
  }

  // ---- topics -------------------------------------------------------------

  Future<Topic> saveTopic(Topic topic) async {
    final index = data.topics.indexWhere((t) => t.id == topic.id);
    if (index >= 0) {
      data.topics[index] = topic;
    } else {
      data.topics.add(topic);
    }
    await _save();
    return topic;
  }

  Future<void> setTopicDone(String id, bool done) async {
    for (final t in data.topics) {
      if (t.id == id) t.done = done;
    }
    await _save();
  }

  ({Topic topic, int index}) removeTopic(String id) {
    final index = data.topics.indexWhere((t) => t.id == id);
    final topic = data.topics.removeAt(index);
    _save();
    return (topic: topic, index: index);
  }

  void restoreTopic(Topic topic, int index) {
    final at = index.clamp(0, data.topics.length);
    data.topics.insert(at, topic);
    _save();
  }

  // ---- sessions -----------------------------------------------------------

  Future<void> addSession({
    required int minutes,
    String? subjectId,
    DateTime? endedAt,
  }) async {
    if (minutes <= 0) return;
    data.sessions.add(
      StudySession(
        id: _newId('ses'),
        minutes: minutes,
        endedAt: endedAt ?? clock.now(),
        subjectId: subjectId,
      ),
    );
    await _save();
  }

  // ---- settings & wholesale -------------------------------------------------

  Future<void> updateSettings(void Function(Settings s) change) async {
    change(data.settings);
    await _save();
  }

  Future<void> replaceAll(AppData next) async {
    data = next;
    await _save();
  }

  Future<void> clearAll() async {
    final settings = Settings(
      leadMinutes: data.settings.leadMinutes,
      remindersOn: data.settings.remindersOn,
      themeMode: data.settings.themeMode,
      focusMinutes: data.settings.focusMinutes,
      breakMinutes: data.settings.breakMinutes,
      remindersAsked: true,
    );
    data = AppData(settings: settings);
    await _save();
  }
}
