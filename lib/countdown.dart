/// Local estimate, never a motor command or proof of motor activity.
class MotorCountdown {
  final Stopwatch _clock = Stopwatch()..start();
  final Duration Function()? elapsed;
  MotorCountdown({this.elapsed});
  Duration get _now => elapsed?.call() ?? _clock.elapsed;
  Duration _anchor = Duration.zero;
  int? _seconds;
  bool running = false;
  bool stopped = false;

  int? get remaining {
    final s = _seconds;
    if (s == null) return null;
    final delta = running ? (_now - _anchor).inSeconds : 0;
    return (s - delta).clamp(0, s).toInt();
  }

  void sync(int? seconds, {required bool active}) {
    if (seconds == null || seconds < 0 || seconds > 7200) {
      invalidate();
      return;
    }
    _seconds = seconds;
    _anchor = _now;
    running = active;
    stopped = false;
  }

  void freeze() {
    _seconds = remaining;
    _anchor = _now;
    running = false;
  }

  void stop() {
    invalidate();
    stopped = true;
  }

  void invalidate() {
    _seconds = null;
    running = false;
    stopped = false;
  }
}
