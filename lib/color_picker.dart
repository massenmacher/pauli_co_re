import 'dart:math' as math;
import 'package:flutter/material.dart';

// UI-only conversion candidates. No Bluetooth transport.
int brightnessByte(int percent) => (percent.clamp(0, 100) * 255 / 100).round();

class PureColorPicker extends StatelessWidget {
  const PureColorPicker({super.key, required this.value, required this.onChanged});
  final HSVColor value;
  final ValueChanged<HSVColor> onChanged;
  @override
  Widget build(BuildContext context) => Column(children: [
    Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340),
      child: AspectRatio(aspectRatio: 1, child: LayoutBuilder(builder: (context, constraints) {
        final d = constraints.maxWidth;
        final center = Offset(d / 2, d / 2);
        final side = d * .39;
        void pick(Offset p) {
          final delta = p - center;
          if (delta.dx.abs() <= side / 2 && delta.dy.abs() <= side / 2) {
            onChanged(value.withSaturation((delta.dx / side + .5).clamp(0.0, 1.0).toDouble())
              .withValue((.5 - delta.dy / side).clamp(0.0, 1.0).toDouble()));
          } else if (delta.distance >= d * .32 && delta.distance <= d * .52) {
            final hue = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
            onChanged(value.withHue(hue));
          }
        }
        return GestureDetector(behavior: HitTestBehavior.opaque,
          onPanDown: (e) => pick(e.localPosition), onPanUpdate: (e) => pick(e.localPosition),
          child: CustomPaint(painter: _WheelPainter(value)));
      })))),
    // Accessible alternatives for users who cannot operate the wheel.
    ExpansionTile(title: const Text('Farbwerte fein einstellen'), children: [
      Text('Farbton ${value.hue.round()}°'),
      Slider(value: value.hue, min: 0, max: 360, onChanged: (v) => onChanged(value.withHue(v % 360))),
      Text('Sättigung ${(value.saturation * 100).round()} %'),
      Slider(value: value.saturation, onChanged: (v) => onChanged(value.withSaturation(v))),
      Text('Farbwert ${(value.value * 100).round()} %'),
      Slider(value: value.value, onChanged: (v) => onChanged(value.withValue(v))),
    ]),
  ]);
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.hsv);
  final HSVColor hsv;
  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    final c = size.center(Offset.zero);
    final radius = d * .41;
    final ring = Rect.fromCircle(center: c, radius: radius);
    const colors = [Color(0xffff0000), Color(0xffffff00), Color(0xff00ff00), Color(0xff00ffff), Color(0xff0000ff), Color(0xffff00ff), Color(0xffff0000)];
    canvas.drawCircle(c, radius, Paint()..style = PaintingStyle.stroke..strokeWidth = d * .16
      ..shader = const SweepGradient(colors: colors).createShader(ring));
    final side = d * .39;
    final rect = Rect.fromCenter(center: c, width: side, height: side);
    canvas.drawRect(rect, Paint()..shader = LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()]).createShader(rect));
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black]).createShader(rect));
    final a = hsv.hue * math.pi / 180;
    final huePoint = c + Offset(math.cos(a), math.sin(a)) * radius;
    final svPoint = Offset(rect.left + side * hsv.saturation, rect.top + side * (1 - hsv.value));
    for (final p in [huePoint, svPoint]) {
      canvas.drawCircle(p, 12, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 5);
      canvas.drawCircle(p, 12, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3);
    }
  }
  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => oldDelegate.hsv != hsv;
}
