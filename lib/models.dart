/// Data model for مذاكرتي. Everything here is plain Dart so it can be
/// serialised to a single JSON document (used for storage and for backups).
library;

const int kSchemaVersion = 1;
const String kAppTag = 'mzakerty';

int _asInt(Object? v, int fallback) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String _asString(Object? v, [String fallback = '']) =>
    v is String ? v : fallback;

bool _asBool(Object? v, [bool fallback = false]) =>
    v is bool ? v : fallback;

DateTime? _asDate(Object? v) {
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v)?.toLocal();
  return null;
}

class Subject {
  Subject({required this.id, required this.name});

  final String id;
  String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  static Subject fromJson(Map<String, dynamic> j) =>
      Subject(id: _asString(j['id']), name: _asString(j['name']));

  Subject copy() => Subject(id: id, name: name);
}

/// A weekly lecture. [day] is 0 for Sunday through 6 for Saturday.
class Lecture {
  Lecture({
    required this.id,
    required this.subjectId,
    required this.day,
    required this.startMin,
    required this.endMin,
    this.hall = '',
    this.note = '',
  });

  final String id;
  String subjectId;
  int day;
  int startMin;
  int endMin;
  String hall;
  String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subjectId': subjectId,
    'day': day,
    'startMin': startMin,
    'endMin': endMin,
    'hall': hall,
    'note': note,
  };

  static Lecture fromJson(Map<String, dynamic> j) => Lecture(
    id: _asString(j['id']),
    subjectId: _asString(j['subjectId']),
    day: _asInt(j['day'], 0).clamp(0, 6),
    startMin: _asInt(j['startMin'], 0).clamp(0, 1439),
    endMin: _asInt(j['endMin'], 0).clamp(0, 1439),
    hall: _asString(j['hall']),
    note: _asString(j['note']),
  );

  Lecture copy() => Lecture(
    id: id,
    subjectId: subjectId,
    day: day,
    startMin: startMin,
    endMin: endMin,
    hall: hall,
    note: note,
  );
}

class Task {
  Task({
    required this.id,
    required this.title,
    required this.dueDate,
    this.done = false,
    this.subjectId,
  });

  final String id;
  String title;
  DateTime dueDate;
  bool done;
  String? subjectId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dueDate': dueDate.toIso8601String(),
    'done': done,
    'subjectId': subjectId,
  };

  static Task fromJson(Map<String, dynamic> j) => Task(
    id: _asString(j['id']),
    title: _asString(j['title']),
    dueDate: _asDate(j['dueDate']) ?? DateTime(2000),
    done: _asBool(j['done']),
    subjectId: (j['subjectId'] as String?)?.isEmpty ?? true
        ? null
        : j['subjectId'] as String,
  );

  Task copy() => Task(
    id: id,
    title: title,
    dueDate: dueDate,
    done: done,
    subjectId: subjectId,
  );
}

class Topic {
  Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    this.done = false,
    this.dueDate,
  });

  final String id;
  String subjectId;
  String title;
  bool done;
  DateTime? dueDate;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subjectId': subjectId,
    'title': title,
    'done': done,
    'dueDate': dueDate?.toIso8601String(),
  };

  static Topic fromJson(Map<String, dynamic> j) => Topic(
    id: _asString(j['id']),
    subjectId: _asString(j['subjectId']),
    title: _asString(j['title']),
    done: _asBool(j['done']),
    dueDate: _asDate(j['dueDate']),
  );

  Topic copy() => Topic(
    id: id,
    subjectId: subjectId,
    title: title,
    done: done,
    dueDate: dueDate,
  );
}

/// One finished focus session.
class StudySession {
  StudySession({
    required this.id,
    required this.minutes,
    required this.endedAt,
    this.subjectId,
  });

  final String id;
  final int minutes;
  final DateTime endedAt;
  final String? subjectId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'minutes': minutes,
    'endedAt': endedAt.toIso8601String(),
    'subjectId': subjectId,
  };

  static StudySession fromJson(Map<String, dynamic> j) => StudySession(
    id: _asString(j['id']),
    minutes: _asInt(j['minutes'], 0),
    endedAt: _asDate(j['endedAt']) ?? DateTime(2000),
    subjectId: (j['subjectId'] as String?)?.isEmpty ?? true
        ? null
        : j['subjectId'] as String,
  );
}

class Settings {
  Settings({
    this.leadMinutes = 15,
    this.remindersOn = true,
    this.themeMode = 'system',
    this.focusMinutes = 25,
    this.breakMinutes = 5,
    this.remindersAsked = false,
  });

  int leadMinutes;
  bool remindersOn;

  /// 'system', 'light' or 'dark'.
  String themeMode;
  int focusMinutes;
  int breakMinutes;
  bool remindersAsked;

  Map<String, dynamic> toJson() => {
    'leadMinutes': leadMinutes,
    'remindersOn': remindersOn,
    'themeMode': themeMode,
    'focusMinutes': focusMinutes,
    'breakMinutes': breakMinutes,
    'remindersAsked': remindersAsked,
  };

  static Settings fromJson(Map<String, dynamic> j) => Settings(
    leadMinutes: _asInt(j['leadMinutes'], 15),
    remindersOn: _asBool(j['remindersOn'], true),
    themeMode: _asString(j['themeMode'], 'system'),
    focusMinutes: _asInt(j['focusMinutes'], 25),
    breakMinutes: _asInt(j['breakMinutes'], 5),
    remindersAsked: _asBool(j['remindersAsked']),
  );

  Settings copy() => Settings(
    leadMinutes: leadMinutes,
    remindersOn: remindersOn,
    themeMode: themeMode,
    focusMinutes: focusMinutes,
    breakMinutes: breakMinutes,
    remindersAsked: remindersAsked,
  );
}

class AppData {
  AppData({
    List<Subject>? subjects,
    List<Lecture>? lectures,
    List<Task>? tasks,
    List<Topic>? topics,
    List<StudySession>? sessions,
    Settings? settings,
  }) : subjects = subjects ?? <Subject>[],
       lectures = lectures ?? <Lecture>[],
       tasks = tasks ?? <Task>[],
       topics = topics ?? <Topic>[],
       sessions = sessions ?? <StudySession>[],
       settings = settings ?? Settings();

  final List<Subject> subjects;
  final List<Lecture> lectures;
  final List<Task> tasks;
  final List<Topic> topics;
  final List<StudySession> sessions;
  Settings settings;

  Map<String, dynamic> toJson() => {
    'subjects': subjects.map((s) => s.toJson()).toList(),
    'lectures': lectures.map((l) => l.toJson()).toList(),
    'tasks': tasks.map((t) => t.toJson()).toList(),
    'topics': topics.map((t) => t.toJson()).toList(),
    'sessions': sessions.map((s) => s.toJson()).toList(),
    'settings': settings.toJson(),
  };

  static AppData fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(Object? raw) {
      if (raw is! List) return const [];
      return raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    }

    final settings = j['settings'];
    return AppData(
      subjects: list(j['subjects']).map(Subject.fromJson).toList(),
      lectures: list(j['lectures']).map(Lecture.fromJson).toList(),
      tasks: list(j['tasks']).map(Task.fromJson).toList(),
      topics: list(j['topics']).map(Topic.fromJson).toList(),
      sessions: list(j['sessions']).map(StudySession.fromJson).toList(),
      settings: settings is Map
          ? Settings.fromJson(settings.cast<String, dynamic>())
          : Settings(),
    );
  }

  Subject? subjectById(String? id) {
    if (id == null) return null;
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  String subjectName(String? id) => subjectById(id)?.name ?? 'من غير مادة';

  List<Lecture> lecturesForDay(int day) =>
      lectures.where((l) => l.day == day).toList()
        ..sort((a, b) => a.startMin.compareTo(b.startMin));

  List<Task> tasksOn(DateTime day) => tasks
      .where((t) => t.dueDate.year == day.year &&
          t.dueDate.month == day.month &&
          t.dueDate.day == day.day)
      .toList()
    ..sort((a, b) => a.done == b.done
        ? a.title.compareTo(b.title)
        : (a.done ? 1 : -1));
}
