import '../clock.dart';

enum TimerPhase { focus, rest }

/// Focus/break timer whose remaining time is always derived from the wall
/// clock, so leaving the screen (or the app) never makes it drift.
class TimerEngine {
  TimerEngine({
    required this.clock,
    required this.focus,
    required this.rest,
  }) : _remaining = focus;

  final Clock clock;

  Duration focus;
  Duration rest;

  TimerPhase phase = TimerPhase.focus;
  bool running = false;
  DateTime? _endAt;
  Duration _remaining;

  void Function(TimerPhase finished)? onPhaseFinished;

  Duration get total => phase == TimerPhase.focus ? focus : rest;

  Duration get remaining {
    if (!running) return _remaining;
    final left = _endAt!.difference(clock.now());
    return left.isNegative ? Duration.zero : left;
  }

  Duration get elapsed {
    final e = total - remaining;
    return e.isNegative ? Duration.zero : e;
  }

  double get progress {
    final t = total.inMilliseconds;
    if (t <= 0) return 0;
    final p = 1 - (remaining.inMilliseconds / t);
    return p.clamp(0.0, 1.0);
  }

  bool get finished => !running && _remaining == Duration.zero;

  void start() {
    if (running) return;
    if (_remaining <= Duration.zero) _remaining = total;
    _endAt = clock.now().add(_remaining);
    running = true;
  }

  void pause() {
    if (!running) return;
    _remaining = remaining;
    running = false;
    _endAt = null;
  }

  void toggle() => running ? pause() : start();

  void reset() {
    running = false;
    _endAt = null;
    _remaining = total;
  }

  /// Replaces the durations while the timer is idle.
  void setDurations({Duration? focus, Duration? rest}) {
    if (focus != null) this.focus = focus;
    if (rest != null) this.rest = rest;
    if (!running) _remaining = total;
  }

  /// Call on every tick. Returns the phase that just finished, if any.
  TimerPhase? tick() {
    if (!running) return null;
    if (remaining > Duration.zero) return null;
    final done = phase;
    running = false;
    _endAt = null;
    phase = done == TimerPhase.focus ? TimerPhase.rest : TimerPhase.focus;
    _remaining = total;
    onPhaseFinished?.call(done);
    return done;
  }
}
