import 'package:material_ui/material_ui.dart';

import '../clock.dart';
import '../data/store.dart';
import '../services/reminders.dart';
import 'forms.dart';
import 'progress_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';
import 'timer_screen.dart';
import 'today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
    required this.clock,
    required this.scheduler,
  });

  final AppStore store;
  final Clock clock;
  final ReminderScheduler scheduler;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _openTimer() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TimerScreen(
          store: widget.store,
          clock: widget.clock,
          scheduler: widget.scheduler,
        ),
      ),
    );
  }

  void _add() {
    switch (_index) {
      case 0:
        showTaskForm(context, widget.store);
      case 1:
        showLectureForm(context, widget.store);
      case 2:
        showTopicForm(context, widget.store);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            TodayScreen(
              store: widget.store,
              clock: widget.clock,
              onOpenTimer: _openTimer,
            ),
            ScheduleScreen(store: widget.store),
            ProgressScreen(store: widget.store, clock: widget.clock),
            SettingsScreen(
              store: widget.store,
              clock: widget.clock,
              scheduler: widget.scheduler,
            ),
          ],
        ),
      ),
      floatingActionButton: _index == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: Text(
                switch (_index) {
                  0 => 'مهمة',
                  1 => 'محاضرة',
                  _ => 'نقطة',
                },
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'النهاردة',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'الجدول',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'التقدم',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
