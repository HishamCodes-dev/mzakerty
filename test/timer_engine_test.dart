import 'package:flutter_test/flutter_test.dart';
import 'package:mzakerty/clock.dart';
import 'package:mzakerty/logic/timer_engine.dart';

void main() {
  late FixedClock clock;
  late TimerEngine engine;

  setUp(() {
    clock = FixedClock(DateTime(2026, 12, 24, 10, 0));
    engine = TimerEngine(
      clock: clock,
      focus: const Duration(minutes: 25),
      rest: const Duration(minutes: 5),
    );
  });

  test('starts with a full focus session', () {
    expect(engine.phase, TimerPhase.focus);
    expect(engine.remaining, const Duration(minutes: 25));
    expect(engine.running, isFalse);
    expect(engine.progress, 0);
  });

  test('remaining time comes from the wall clock', () {
    engine.start();
    clock.advance(const Duration(minutes: 10));
    expect(engine.remaining, const Duration(minutes: 15));
    expect(engine.progress, closeTo(0.4, 0.001));
  });

  test('leaving the screen for an hour still ends the session', () {
    engine.start();
    clock.advance(const Duration(hours: 1));
    expect(engine.remaining, Duration.zero);
    expect(engine.tick(), TimerPhase.focus);
  });

  test('pause holds the remaining time and resume continues it', () {
    engine.start();
    clock.advance(const Duration(minutes: 5));
    engine.pause();
    clock.advance(const Duration(minutes: 30));
    expect(engine.remaining, const Duration(minutes: 20));
    expect(engine.running, isFalse);
    engine.start();
    clock.advance(const Duration(minutes: 20));
    expect(engine.tick(), TimerPhase.focus);
  });

  test('finishing focus switches to a break and reports the phase once', () {
    var finished = <TimerPhase>[];
    engine.onPhaseFinished = finished.add;
    engine.start();
    clock.advance(const Duration(minutes: 25));
    expect(engine.tick(), TimerPhase.focus);
    expect(engine.tick(), isNull);
    expect(finished, [TimerPhase.focus]);
    expect(engine.phase, TimerPhase.rest);
    expect(engine.remaining, const Duration(minutes: 5));
    expect(engine.running, isFalse);
  });

  test('finishing a break goes back to focus', () {
    engine.start();
    clock.advance(const Duration(minutes: 25));
    engine.tick();
    engine.start();
    clock.advance(const Duration(minutes: 5));
    expect(engine.tick(), TimerPhase.rest);
    expect(engine.phase, TimerPhase.focus);
    expect(engine.remaining, const Duration(minutes: 25));
  });

  test('reset returns to a full session and stops', () {
    engine.start();
    clock.advance(const Duration(minutes: 12));
    engine.reset();
    expect(engine.running, isFalse);
    expect(engine.remaining, const Duration(minutes: 25));
    expect(engine.progress, 0);
  });

  test('durations can be changed while idle only', () {
    engine.setDurations(focus: const Duration(minutes: 50));
    expect(engine.remaining, const Duration(minutes: 50));
    engine.start();
    clock.advance(const Duration(minutes: 10));
    engine.setDurations(focus: const Duration(minutes: 15));
    expect(engine.remaining, const Duration(minutes: 40));
    expect(engine.focus, const Duration(minutes: 15));
  });
}
