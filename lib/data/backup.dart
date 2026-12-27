import 'dart:convert';

import '../models.dart';

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What a backup file contains, shown to the user before restoring.
class BackupPreview {
  const BackupPreview({
    required this.schemaVersion,
    required this.exportedAt,
    required this.subjects,
    required this.lectures,
    required this.topics,
    required this.tasks,
    required this.sessions,
  });

  final int schemaVersion;
  final DateTime? exportedAt;
  final int subjects;
  final int lectures;
  final int topics;
  final int tasks;
  final int sessions;

  String get summary =>
      'المحاضرات: $lectures · المواد: $subjects · النقط: $topics · '
      'المهام: $tasks · جلسات المذاكرة: $sessions';
}

class BackupService {
  const BackupService();

  static const int version = kSchemaVersion;
  static const String _tag = kAppTag;

  static String encode(AppData data, DateTime now) => jsonEncode({
    'app': _tag,
    'schemaVersion': version,
    'exportedAt': now.toIso8601String(),
    'data': data.toJson(),
  });

  static String suggestedFileName(DateTime now) =>
      'mzakerty-backup-${now.year}-${_two(now.month)}-${_two(now.day)}.json';

  static Map<String, dynamic> _envelope(String raw) {
    Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } catch (_) {
      throw const BackupException('الملف مش نسخة احتياطية صالحة.');
    }
    if (parsed is! Map) {
      throw const BackupException('الملف مش نسخة احتياطية صالحة.');
    }
    final map = parsed.cast<String, dynamic>();
    if (map['app'] != _tag) {
      throw const BackupException('الملف ده مش نسخة احتياطية من مذاكرتي.');
    }
    final rawVersion = map['schemaVersion'];
    final fileVersion = rawVersion is int
        ? rawVersion
        : int.tryParse('$rawVersion');
    if (fileVersion == null) {
      throw const BackupException('الملف مش نسخة احتياطية صالحة.');
    }
    if (fileVersion > version) {
      throw const BackupException(
        'النسخة دي من إصدار أحدث من التطبيق. حدّث التطبيق الأول وبعدين استرجعها.',
      );
    }
    if (map['data'] is! Map) {
      throw const BackupException('الملف ناقص بيانات.');
    }
    return map;
  }

  static BackupPreview preview(String raw) {
    final map = _envelope(raw);
    final data = (map['data'] as Map).cast<String, dynamic>();
    int count(String key) => data[key] is List ? (data[key] as List).length : 0;
    return BackupPreview(
      schemaVersion: map['schemaVersion'] is int
          ? map['schemaVersion'] as int
          : int.parse('${map['schemaVersion']}'),
      exportedAt: map['exportedAt'] is String
          ? DateTime.tryParse(map['exportedAt'] as String)
          : null,
      subjects: count('subjects'),
      lectures: count('lectures'),
      topics: count('topics'),
      tasks: count('tasks'),
      sessions: count('sessions'),
    );
  }

  static AppData decode(String raw) {
    final map = _envelope(raw);
    try {
      return AppData.fromJson((map['data'] as Map).cast<String, dynamic>());
    } catch (_) {
      throw const BackupException('مش عارف أقرا البيانات اللي في الملف.');
    }
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}
