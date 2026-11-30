import 'package:flutter_test/flutter_test.dart';
import 'package:pure_wiegensteuerung/motor_state.dart';

void main() {
  MotorSnapshot snapshot(Map<String, String> values) =>
      MotorSnapshot.fromValues((key) => values[key]);

  test('reported error and inactive motor are distinct', () {
    final s = snapshot({'running': '0', 'errorState': '1', 'remaining': '154', 'total': '240', 'swing': '10'});
    expect(s.errorState, MotorErrorState.reported);
    expect(s.activity, MotorActivity.inactive);
    expect(s.startStatusClear, isFalse);
    expect(s.fraction, closeTo(154 / 240, 0.00001));
  });

  test('unknown and invalid status fail closed', () {
    for (final value in ['', '2', '00']) {
      expect(snapshot({'running': '0', 'errorState': value}).startStatusClear, isFalse);
    }
    expect(snapshot({'running': '0'}).errorState, MotorErrorState.unknown);
    expect(snapshot({'errorState': '0'}).startStatusClear, isFalse);
    expect(snapshot({'running': '1', 'errorState': '0'}).startStatusClear, isFalse);
  });

  test('clear status is necessary but does not enable commands', () {
    expect(snapshot({'running': '0', 'errorState': '0'}).startStatusClear, isTrue);
    expect(snapshot({'remaining': '241', 'total': '240'}).fraction, isNull);
    expect(snapshot({'remaining': '0', 'total': '0'}).fraction, isNull);
    expect(snapshot({}).fraction, isNull);
  });

  test('observed original app UI limits', () {
    expect([minSwing, maxSwing, minMinutes, maxMinutes], [10, 20, 1, 120]);
  });
}
