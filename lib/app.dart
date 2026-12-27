import 'package:material_ui/material_ui.dart';

import 'clock.dart';
import 'data/store.dart';
import 'models.dart';
import 'screens/home_shell.dart';
import 'services/reminders.dart';
import 'theme.dart';

class MzakertyApp extends StatefulWidget {
  const MzakertyApp({
    super.key,
    required this.store,
    required this.scheduler,
    this.clock = const SystemClock(),
  });

  final AppStore store;
  final ReminderScheduler scheduler;
  final Clock clock;

  @override
  State<MzakertyApp> createState() => _MzakertyAppState();
}

class _MzakertyAppState extends State<MzakertyApp> {
  String _reminderSignature = '';

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final settings = widget.store.data.settings;
    if (!settings.remindersAsked) {
      await widget.scheduler.requestPermissions();
      await widget.store.updateSettings((s) => s.remindersAsked = true);
    }
    await _syncReminders(force: true);
  }

  void _onStoreChanged() {
    _syncReminders();
  }

  Future<void> _syncReminders({bool force = false}) async {
    final data = widget.store.data;
    final settings = data.settings;
    final signature = [
      settings.remindersOn,
      settings.leadMinutes,
      for (final l in data.lectures) '${l.id}:${l.day}:${l.startMin}:${l.endMin}',
    ].join('|');
    if (!force && signature == _reminderSignature) return;
    _reminderSignature = signature;
    await widget.scheduler.syncLectures(data, settings);
  }

  ThemeMode get _themeMode => switch (widget.store.data.settings.themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => MaterialApp(
        title: 'مذاكرتي',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: _themeMode,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: HomeShell(
          store: widget.store,
          clock: widget.clock,
          scheduler: widget.scheduler,
        ),
      ),
    );
  }
}

/// Exposed for tests: a ready-to-render app around an in-memory store.
Widget buildTestApp({
  required AppStore store,
  ReminderScheduler? scheduler,
  Clock clock = const SystemClock(),
}) => MzakertyApp(
  store: store,
  scheduler: scheduler ?? NoopReminderScheduler(),
  clock: clock,
);

/// Convenience used by main() and tests.
AppData emptyData() => AppData();
