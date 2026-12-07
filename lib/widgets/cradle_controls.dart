import 'package:flutter/material.dart';

class TimerRing extends StatelessWidget {
  final double fraction;
  final String time;
  final String label;
  final String stateLabel;
  const TimerRing({super.key, required this.fraction, required this.time, required this.label, required this.stateLabel});

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(child: CircularProgressIndicator(value: fraction, strokeWidth: 10, backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest, color: const Color(0xffed809b))),
          Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(time, style: Theme.of(context).textTheme.displayMedium)),
            Text(label, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(stateLabel, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ])),
        ]),
      ),
    ),
  );
}

class ValueStepper extends StatelessWidget {
  final String label;
  final String value;
  final String decrementLabel;
  final String incrementLabel;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  const ValueStepper({super.key, required this.label, required this.value, required this.decrementLabel, required this.incrementLabel, this.onDecrease, this.onIncrease});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(children: [
      IconButton.outlined(tooltip: decrementLabel, onPressed: onDecrease, icon: const Icon(Icons.remove)),
      Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(label, textAlign: TextAlign.center),
        Text(value, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
      ])),
      IconButton.outlined(tooltip: incrementLabel, onPressed: onIncrease, icon: const Icon(Icons.add)),
    ])),
  );
}

class DeviceStatusBar extends StatelessWidget {
  final String deviceName;
  final int? battery;
  final bool? mainsAtStartup;
  final bool connected;
  const DeviceStatusBar({super.key, required this.deviceName, required this.battery, required this.mainsAtStartup, required this.connected});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final percent = battery != null && battery! >= 0 && battery! <= 100 ? battery : null;
    final green = colors.brightness == Brightness.dark ? const Color(0xff81c99b) : const Color(0xff29784c);
    final connectionColor = connected ? green : colors.onSurfaceVariant;
    final powerLabel = mainsAtStartup == true ? 'Netzversorgung beim Einschalten' : mainsAtStartup == false ? 'Akkubetrieb beim Einschalten' : 'Versorgung beim Einschalten unbekannt';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Icon(connected ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: connectionColor, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(deviceName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall)),
          const SizedBox(width: 12),
          Tooltip(message: powerLabel, child: Semantics(
            label: 'Akkustand ${percent == null ? "unbekannt" : "$percent Prozent"}. $powerLabel',
            excludeSemantics: true,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              CustomPaint(size: const Size(32, 16), painter: _BatteryPainter(percent: percent, outline: colors.onSurfaceVariant, fill: percent != null && percent <= 20 ? colors.error : green)),
              const SizedBox(width: 6),
              Text(percent == null ? '— %' : '$percent %', style: Theme.of(context).textTheme.titleSmall),
              if (mainsAtStartup == true) ...[
                const SizedBox(width: 4),
                Icon(Icons.power, size: 16, color: green),
              ],
            ]),
          )),
        ]),
      ),
    );
  }
}

class _BatteryPainter extends CustomPainter {
  final int? percent;
  final Color outline;
  final Color fill;
  const _BatteryPainter({required this.percent, required this.outline, required this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(1, 1, size.width - 5, size.height - 2), const Radius.circular(3));
    final border = Paint()..color = outline..style = PaintingStyle.stroke..strokeWidth = 1.4;
    canvas.drawRRect(body, border);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width - 3, size.height * .32, 2, size.height * .36), const Radius.circular(1)), Paint()..color = outline);
    final fraction = (percent ?? 0) / 100;
    if (fraction > 0) {
      final inner = Rect.fromLTWH(3.5, 3.5, (size.width - 10) * fraction, size.height - 7);
      canvas.drawRRect(RRect.fromRectAndRadius(inner, const Radius.circular(1)), Paint()..color = fill);
    }
  }

  @override
  bool shouldRepaint(covariant _BatteryPainter oldDelegate) => oldDelegate.percent != percent || oldDelegate.outline != outline || oldDelegate.fill != fill;
}

class InitialDurationSlider extends StatelessWidget {
  final int minutes;
  final int minimum;
  final int maximum;
  final ValueChanged<int>? onChanged;
  const InitialDurationSlider({super.key, required this.minutes, required this.minimum, required this.maximum, required this.onChanged});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 8), child: Column(children: [
      const Text('Laufzeit'),
      Text('$minutes min', style: Theme.of(context).textTheme.headlineSmall),
      Row(children: [
        IconButton.outlined(tooltip: 'Laufzeit um eine Minute reduzieren', onPressed: onChanged != null && minutes > minimum ? () => onChanged!(minutes - 1) : null, icon: const Icon(Icons.remove)),
        Expanded(child: Slider(
          value: minutes.toDouble(), min: minimum.toDouble(), max: maximum.toDouble(),
          divisions: maximum - minimum, label: '$minutes min',
          semanticFormatterCallback: (v) => '${v.round()} Minuten',
          onChanged: onChanged == null ? null : (v) => onChanged!(v.round()),
        )),
        IconButton.outlined(tooltip: 'Laufzeit um eine Minute erhöhen', onPressed: onChanged != null && minutes < maximum ? () => onChanged!(minutes + 1) : null, icon: const Icon(Icons.add)),
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('$minimum min', style: Theme.of(context).textTheme.bodySmall),
        Text('$maximum min', style: Theme.of(context).textTheme.bodySmall),
      ]),
    ])),
  );
}
