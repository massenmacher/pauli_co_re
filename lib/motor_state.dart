/// Observed GATT state, not a safety interlock or a command protocol.
enum MotorActivity { unknown, inactive, active }
enum MotorErrorState { unknown, clear, reported }

// Limits observed in the original app UI, not hardware safety limits.
const minSwing = 10;
const maxSwing = 20;
const minMinutes = 1;
const maxMinutes = 120;

class MotorSnapshot {
  final MotorActivity activity;
  final MotorErrorState errorState;
  final int? remaining;
  final int? total;
  final int? swing;
  const MotorSnapshot({required this.activity, this.errorState = MotorErrorState.unknown, this.remaining, this.total, this.swing});

  factory MotorSnapshot.fromValues(String? Function(String) read) {
    int? number(String key) {
      final value = int.tryParse(read(key) ?? '');
      return value != null && value >= 0 ? value : null;
    }
    final run = read('running');
    final error = read('errorState');
    return MotorSnapshot(
      activity: run == '1' ? MotorActivity.active : run == '0' ? MotorActivity.inactive : MotorActivity.unknown,
      errorState: error == '0' ? MotorErrorState.clear : error == '1' ? MotorErrorState.reported : MotorErrorState.unknown,
      remaining: number('remaining'), total: number('total'), swing: number('swing'),
    );
  }
  // Necessary condition only; no motor commands are enabled by this flag.
  bool get startStatusClear => errorState == MotorErrorState.clear && activity == MotorActivity.inactive;
  String get errorLabel => switch (errorState) {
    MotorErrorState.clear => 'Kein Fehler gemeldet',
    MotorErrorState.reported => 'Ein Fehler ist aufgetreten',
    MotorErrorState.unknown => 'Fehlerstatus unbekannt',
  };
  bool get timerConsistent => remaining != null && total != null && remaining! <= total!;
  double? get fraction => timerConsistent && total! > 0 ? remaining! / total! : null;
  String get label => switch (activity) {
    MotorActivity.active => 'Aktiv gemeldet',
    MotorActivity.inactive => 'Inaktiv (Pause/Stopp unklar)',
    MotorActivity.unknown => 'Zustand unbekannt',
  };
}
