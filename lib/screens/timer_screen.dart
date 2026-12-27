import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../clock.dart';
import '../data/store.dart';
import '../format.dart';
import '../logic/timer_engine.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.store,
    required this.clock,
    required this.scheduler,
  });

  final AppStore store;
  final Clock clock;
  final ReminderScheduler scheduler;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late TimerEngine _engine;
  Timer? _ticker;
  String? _subjectId;

  @override
  void initState() {
    super.initState();
    final settings = widget.store.data.settings;
    _engine = TimerEngine(
      clock: widget.clock,
      focus: Duration(minutes: settings.focusMinutes),
      rest: Duration(minutes: settings.breakMinutes),
    )..onPhaseFinished = _onPhaseFinished;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _onPhaseFinished(TimerPhase phase) async {
    if (phase == TimerPhase.focus) {
      await widget.store.addSession(
        minutes: _engine.focus.inMinutes,
        subjectId: _subjectId,
      );
    }
    await widget.scheduler.cancelTimerEnd();
    if (mounted) setState(() {});
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final finished = _engine.tick();
      if (finished != null) {
        _ticker?.cancel();
        _ticker = null;
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _toggle() async {
    if (_engine.running) {
      _engine.pause();
      _ticker?.cancel();
      _ticker = null;
      await widget.scheduler.cancelTimerEnd();
    } else {
      _engine.start();
      _startTicker();
      final endAt = widget.clock.now().add(_engine.remaining);
      await widget.scheduler.scheduleTimerEnd(
        endAt,
        body: _engine.phase == TimerPhase.focus
            ? 'خلص وقت التركيز. خد بريك ${_engine.rest.inMinutes} دقيقة.'
            : 'خلص البريك. يلا نرجع نذاكر.',
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _reset() async {
    _engine.reset();
    _ticker?.cancel();
    _ticker = null;
    await widget.scheduler.cancelTimerEnd();
    if (mounted) setState(() {});
  }

  Future<void> _setDurations({int? focus, int? rest}) async {
    if (_engine.running) return;
    if (focus != null) {
      _engine.setDurations(focus: Duration(minutes: focus));
      await widget.store.updateSettings((s) => s.focusMinutes = focus);
    }
    if (rest != null) {
      _engine.setDurations(rest: Duration(minutes: rest));
      await widget.store.updateSettings((s) => s.breakMinutes = rest);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.store.data;
    final isFocus = _engine.phase == TimerPhase.focus;

    return Scaffold(
      appBar: AppBar(title: const Text('مؤقت المذاكرة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    height: 240,
                    child: CircularProgressIndicator(
                      value: _engine.progress,
                      strokeWidth: 14,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isFocus ? 'تركيز' : 'راحة',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: kAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timerLabel(_engine.remaining),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _toggle,
                  icon: Icon(
                    _engine.running ? Icons.pause : Icons.play_arrow,
                    size: 20,
                  ),
                  label: Text(_engine.running ? 'وقف مؤقت' : 'ابدأ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.refresh, size: 20),
                  label: const Text('إعادة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SectionCard(
            title: 'الجلسة على مادة',
            child: DropdownButtonFormField<String?>(
              initialValue: _subjectId,
              decoration: const InputDecoration(labelText: 'المادة'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('من غير مادة'),
                ),
                for (final subject in data.subjects)
                  DropdownMenuItem<String?>(
                    value: subject.id,
                    child: Text(subject.name),
                  ),
              ],
              onChanged: (value) => setState(() => _subjectId = value),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'المدد',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('مدة التركيز', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final minutes in const [15, 25, 45, 50])
                      ChoiceChip(
                        label: Text('$minutes دقيقة'),
                        selected: _engine.focus.inMinutes == minutes,
                        onSelected: (selected) {
                          if (selected) _setDurations(focus: minutes);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('مدة الراحة', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final minutes in const [5, 10, 15])
                      ChoiceChip(
                        label: Text('$minutes دقايق'),
                        selected: _engine.rest.inMinutes == minutes,
                        onSelected: (selected) {
                          if (selected) _setDurations(rest: minutes);
                        },
                      ),
                  ],
                ),
                if (_engine.running) ...[
                  const SizedBox(height: 10),
                  Text(
                    'الوقت شغال، وقّفه لو عايز تغيّر المدد.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
