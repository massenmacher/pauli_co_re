import 'package:flutter_test/flutter_test.dart';
import 'package:pure_wiegensteuerung/countdown.dart';

void main() {
  test('countdown advances only while active and resyncs', () {
    var now = Duration.zero;
    final timer = MotorCountdown(elapsed: () => now);
    timer.sync(300, active: true);
    now += const Duration(seconds: 10);
    expect(timer.remaining, 290);
    timer.freeze();
    now += const Duration(seconds: 20);
    expect(timer.remaining, 290);
    timer.sync(350, active: true);
    now += const Duration(seconds: 1);
    expect(timer.remaining, 349);
    now += const Duration(seconds: 400);
    expect(timer.remaining, 0);
  });

  test('stop and invalidation are distinct from an elapsed timer', () {
    final timer = MotorCountdown();
    timer.sync(60, active: false);
    timer.stop();
    expect(timer.stopped, isTrue);
    expect(timer.remaining, isNull);
    timer.invalidate();
    expect(timer.stopped, isFalse);
    expect(timer.running, isFalse);
    timer.sync(7201, active: true);
    expect(timer.remaining, isNull);
  });
}
