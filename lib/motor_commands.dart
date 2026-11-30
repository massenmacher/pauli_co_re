import 'motor_state.dart';

typedef ReadMotorValue = Future<String?> Function(String key);
typedef ConfirmMotorWrite = Future<String?> Function(String key, String payload);

/// Bench-test command sequencing only. The firmware remains responsible for
/// its protective functions. Never writes the error characteristic.
class MotorCommands {
  final ReadMotorValue read;
  final ConfirmMotorWrite writeConfirmed;
  const MotorCommands({required this.read, required this.writeConfirmed});

  Future<void> _requireClear() async {
    if (await read('errorState') != '0') {
      throw StateError('Fehler gemeldet oder Fehlerstatus unbekannt');
    }
  }

  Future<String> _activity() async {
    final value = await read('running');
    if (value != '0' && value != '1') {
      throw StateError('Motoraktivität unbekannt');
    }
    return value!;
  }

  Future<void> _requireInactive() async {
    if (await _activity() != '0') throw StateError('Motor meldet aktiv');
  }

  Future<void> _set(String key, String value, {bool countdown = false}) async {
    final actual = await writeConfirmed(key, value);
    if (actual == value) return;
    if (countdown && key == 'remaining') {
      final expected = int.tryParse(value);
      final received = int.tryParse(actual ?? '');
      // A timer may tick during the targeted read-back; do not retry writes.
      if (expected != null && received != null &&
          received >= 0 && received <= expected && expected - received <= 2) {
        return;
      }
    }
    throw StateError('Keine passende Rückmeldung für $key: ${actual ?? "unbekannt"}');
  }

  Future<void> startNew({required int swing, required int minutes}) async {
    if (swing < minSwing || swing > maxSwing || minutes < minMinutes || minutes > maxMinutes) {
      throw RangeError('Außerhalb der beobachteten App-Einstellgrenzen');
    }
    await _requireClear();
    await _requireInactive();
    // Observed normal-start sequence, deliberately without error reset.
    await _set('running', '0');
    await _set('swing', '$swing');
    await _set('remaining', '${minutes * 60}');
    await _requireClear();
    await _requireInactive();
    await _set('running', '1');
    await read('remaining');
  }

  Future<void> resume() async {
    await _requireClear();
    await _requireInactive();
    final remaining = int.tryParse(await read('remaining') ?? '');
    final swing = int.tryParse(await read('swing') ?? '');
    if (remaining == null || remaining <= 0 || remaining > maxMinutes * 60 ||
        swing == null || swing < minSwing || swing > maxSwing) {
      throw StateError('Restlaufzeit oder Schwingstärke außerhalb der Testgrenzen');
    }
    await _requireClear();
    await _requireInactive();
    await _set('running', '1');
    await read('remaining');
  }

  // Pause and stop had the same observed on-wire command.
  // Stop remains available even when a fault is reported.
  Future<void> stop() => _set('running', '0');

  Future<void> setSwing(int swing) async {
    if (swing < minSwing || swing > maxSwing) throw RangeError('Schwingstärke');
    await _requireClear();
    await _activity();
    await _set('swing', '$swing');
  }

  Future<void> changeRemaining(int deltaSeconds) async {
    if (deltaSeconds != 60 && deltaSeconds != -60) throw RangeError('Zeitschritt');
    await _requireClear();
    final activity = await _activity();
    final old = int.tryParse(await read('remaining') ?? '');
    if (old == null || old < 0 || old > maxMinutes * 60) {
      throw StateError('Restlaufzeit unbekannt oder außerhalb der Testgrenzen');
    }
    final next = old + deltaSeconds;
    if (next < minMinutes * 60 || next > maxMinutes * 60) {
      throw RangeError('Restlaufzeit muss zwischen 60 und 7200 Sekunden liegen');
    }
    await _set('remaining', '$next', countdown: activity == '1');
  }
}
