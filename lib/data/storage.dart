import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the app keeps its single JSON document.
abstract class DataStorage {
  Future<String?> read();
  Future<void> write(String contents);
  Future<void> clear();
}

class FileStorage implements DataStorage {
  FileStorage(this.file);

  final File file;

  static Future<FileStorage> open() async {
    final dir = await getApplicationSupportDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return FileStorage(File('${dir.path}/mzakerty_data.json'));
  }

  @override
  Future<String?> read() async {
    try {
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String contents) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(contents, flush: true);
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
  }

  @override
  Future<void> clear() async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Nothing to clear.
    }
  }
}

class MemoryStorage implements DataStorage {
  MemoryStorage([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String contents) async => value = contents;

  @override
  Future<void> clear() async => value = null;
}
