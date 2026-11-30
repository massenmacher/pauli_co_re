/// Observed GATT state, not a safety interlock or a command protocol.
enum MotorActivity { unknown, inactive, active }

class MotorSnapshot {
  final MotorActivity activity;
  final int? remaining;
  final int? total;
  final int? swing;
  const MotorSnapshot({required this.activity, this.remaining, this.total, this.swing});

  factory MotorSnapshot.fromValues(String? Function(String) read) {
    int? number(String key) {
      final value = int.tryParse(read(key) ?? '');
      return value != null && value >= 0 ? value : null;
    }
    final run = read('running');
    return MotorSnapshot(
      activity: run == '1' ? MotorActivity.active : run == '0' ? MotorActivity.inactive : MotorActivity.unknown,
      remaining: number('remaining'), total: number('total'), swing: number('swing'),
    );
  }
  bool get timerConsistent => remaining != null && total != null && remaining! <= total!;
  double? get fraction => timerConsistent && total! > 0 ? remaining! / total! : null;
  String get label => switch (activity) {
    MotorActivity.active => 'Aktiv gemeldet',
    MotorActivity.inactive => 'Inaktiv (Pause/Stopp unklar)',
    MotorActivity.unknown => 'Zustand unbekannt',
  };
}
