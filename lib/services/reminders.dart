import '../models.dart';

abstract class ReminderScheduler {
  Future<void> init();
  Future<void> requestPermissions();
  Future<void> syncLectures(AppData data, Settings settings);
  Future<void> scheduleTimerEnd(DateTime endAt, {required String body});
  Future<void> cancelTimerEnd();
}

class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<void> init() async {}

  @override
  Future<void> requestPermissions() async {}

  @override
  Future<void> syncLectures(AppData data, Settings settings) async {}

  @override
  Future<void> scheduleTimerEnd(DateTime endAt, {required String body}) async {}

  @override
  Future<void> cancelTimerEnd() async {}
}
