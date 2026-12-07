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
