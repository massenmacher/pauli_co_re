import 'package:flutter_test/flutter_test.dart';
import 'package:pure_wiegensteuerung/color_picker.dart';
void main() {
  test('8-bit candidate scales and clamps', () {
    expect([0,25,50,75,100].map(brightnessByte).toList(), [0,64,128,191,255]);
    expect(brightnessByte(-1), 0);
    expect(brightnessByte(101), 255);
  });
}
