import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'protocol.dart';
import 'motor_state.dart';
import 'motor_commands.dart';
import 'countdown.dart';
import 'color_picker.dart';
import 'widgets/cradle_controls.dart';

void main() => runApp(const PureApp());

class PureApp extends StatelessWidget {
  const PureApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'P&C Steuerung',
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xff26384d)),
    home: const PureHome(),
  );
}

class PureHome extends StatefulWidget {
  const PureHome({super.key});
  @override
  State<PureHome> createState() => _PureHomeState();
}

class _PureHomeState extends State<PureHome> {
  int tab = 0;
  bool developerMode = false;
  bool demoMode = false;
  double level = 16;
  HSVColor demoHsv = const HSVColor.fromAHSV(1, 240, 1, 1);
  double brightness = 100;
  int minutes = 15;
  int seconds = 0;
  Timer? demoTimer;
  bool demoPaused = false;
  bool hadConnection = false;
  Timer? freshnessTimer;
  final motorEvents = <Map<String, dynamic>>[];
  void recordMotorEvent(String key, String? value, String source) {
    if (!['running', 'remaining', 'total', 'swing', 'errorState', 'connection'].contains(key)) return;
    motorEvents.add({'time': DateTime.now().toIso8601String(), 'field': key, 'value': value, 'source': source});
    if (motorEvents.length > 300) motorEvents.removeAt(0);
  }
  bool scanning = false;
  bool busy = false;
  String status = 'Nicht verbunden';
  BluetoothAdapterState adapter = BluetoothAdapterState.unknown;
  List<ScanResult> results = [];
  String deviceSort = 'pure';
  BluetoothDevice? activeDevice;
  List<Map<String, dynamic>> profile = [];
  String? profileName;
  Map<String, String> deviceInformation = {};
  StreamSubscription<List<ScanResult>>? scanSub;
  StreamSubscription<BluetoothAdapterState>? adapterSub;
  StreamSubscription<bool>? scanningSub;
  StreamSubscription<BluetoothConnectionState>? connectionSub;

  Map<String, BluetoothCharacteristic> readable = {};
  Map<String, String?> values = {};
  Map<String, DateTime> sampled = {};
  Timer? poll;
  bool pollingEnabled = false;
  bool motorTest = false;
  bool motorBusy = false;
  bool motorPaused = false;
  final countdown = MotorCountdown();
  bool expiryChecked = false;
  int? displayTotal;
  void syncCountdown() {
    if (motorUncertain || faultReported || values['errorState'] != '0' || !['0','1'].contains(values['running'])) { countdown.invalidate(); return; }
    if (countdown.stopped && values['running'] == '0') return;
    final remaining = int.tryParse(values['remaining'] ?? '');
    countdown.sync(remaining, active: values['running'] == '1');
    if (remaining != null && remaining > 0) expiryChecked = false;
  }
  bool motorUncertain = false;
  int targetMinutes = 5;
  int targetSwing = 10;
  String motorStatus = '';
  final subscribed = <String>{};
  bool get motorReady => activeDevice != null && !busy && !reading && !writingLight && !motorBusy && motorTest;
  bool get motorSettingsReady => motorReady && !motorUncertain && !faultReported && values['errorState'] == '0';
  void configurePoll() {
    poll?.cancel(); poll = null;
    if (pollingEnabled && activeDevice != null) poll = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
  }
  Future<void> enableMotorTest(bool enable) async {
    if (!enable) {
      if (current('running') != '0' || motorBusy || motorPaused || motorUncertain) return;
      setState(() { motorTest = false; motorPaused = false; }); return;
    }
    final epoch = generation;
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Motor-Testmodus'),
      content: const Text('Nur beaufsichtigter Test ohne Baby. Physischer Ausschalter muss erreichbar sein. Keine geprüfte Ersatzsteuerung. Schutzfehler werden nicht zurückgesetzt.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Test freigeben'))],
    ));
    if (!mounted || epoch != generation || activeDevice == null || busy || motorBusy || writingLight || reading || ok != true) return;
    setState(() => motorTest = true);
  }
  bool reading = false;
  bool writingLight = false;
  bool lightDraft = false;
  String lightStatus = '';
  final notifySubs = <StreamSubscription<List<int>>>[];
  bool get canWriteLight => activeDevice != null && !busy && !reading && !writingLight && !motorBusy && values['running'] == '0' && values['errorState'] == '0' && !faultReported && values['rgb'] != null && values['brightness'] != null;
  // A reported fault is retained until a fresh explicit read or notification clears it.
  bool faultReported = false;
  int generation = 0;
  bool get demoRunning => demoTimer?.isActive ?? false;
  String get clock => formatDuration(seconds);
  String formatDuration(int n) {
    final mm = ((n ~/ 60) % 60).toString().padLeft(2, '0');
    final ss = (n % 60).toString().padLeft(2, '0');
    return n >= 3600 ? '${n ~/ 3600}:$mm:$ss' : '$mm:$ss';
  }

  @override
  void initState() {
    super.initState();
    freshnessTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || activeDevice == null) return;
      setState(() {});
      if (countdown.running && countdown.remaining == 0 && !expiryChecked && !busy && !reading && !writingLight && !motorBusy) {
        expiryChecked = true;
        unawaited(refresh());
      }
    });
    adapterSub = FlutterBluePlus.adapterState.listen((value) {
      if (mounted) setState(() => adapter = value);
    }, onError: (Object e) => message('Bluetooth: $e'));
    scanSub = FlutterBluePlus.scanResults.listen((value) {
      if (mounted) setState(() => results = [...value]);
    }, onError: (Object e) => message('Suche: $e'));
    scanningSub = FlutterBluePlus.isScanning.listen((value) {
      if (mounted) setState(() => scanning = value);
    });
  }

  String nameOf(ScanResult r) => r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName;
  bool isPureCandidate(ScanResult r) {
    final name = nameOf(r).toLowerCase();
    return name.contains('pauli') || name.contains('pure') ||
        r.advertisementData.serviceUuids.any((id) => isCandidate(id.toString()));
  }

  List<ScanResult> get sortedDevices {
    final sorted = [...results];
    int byName(ScanResult a, ScanResult b) {
      final an = nameOf(a).trim().toLowerCase();
      final bn = nameOf(b).trim().toLowerCase();
      if (an.isEmpty != bn.isEmpty) return an.isEmpty ? 1 : -1;
      final order = an.compareTo(bn);
      return order != 0 ? order : a.device.remoteId.toString().compareTo(b.device.remoteId.toString());
    }
    sorted.sort((a, b) {
      if (deviceSort == 'name') return byName(a, b);
      if (deviceSort == 'pure') {
        final ap = isPureCandidate(a);
        final bp = isPureCandidate(b);
        if (ap != bp) return ap ? -1 : 1;
        if (!ap) return byName(a, b);
      }
      final signal = b.rssi.compareTo(a.rssi);
      return signal != 0 ? signal : byName(a, b);
    });
    return sorted;
  }

  void message(String text) {
    if (mounted) setState(() => status = text);
  }
  Future<void> scan() async {
    if (busy) return;
    try {
      if (scanning) { await FlutterBluePlus.stopScan(); return; }
      if (activeDevice != null) { message('Bitte zuerst die Verbindung trennen.'); return; }
      setState(() {results = []; status = 'Gerätesuche …';});
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 12));
    } catch (e) { message('Suche fehlgeschlagen: $e'); }
  }
  Future<void> inspect(ScanResult r) async {
    if (busy || reading || activeDevice != null) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Gerät verbinden'),
      content: Text('Mit ${nameOf(r).isEmpty ? "diesem Bluetooth-Gerät" : nameOf(r)} verbinden? Bitte die Original-App vorher trennen.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Verbinden'))],
    ));
    if (!mounted || confirmed != true || busy || reading || activeDevice != null) return;
    setState(() {busy = true; profile = []; profileName = null; deviceInformation = {}; status = 'Verbinde …';});
    final d = r.device;
    try {
      await FlutterBluePlus.stopScan();
      await d.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 15),
        mtu: null,
      );
      if (!mounted) { await d.disconnect(); return; }
      activeDevice = d;
      hadConnection = true;
      demoTimer?.cancel();
      demoMode = false;
      demoPaused = false;
      seconds = 0;
      recordMotorEvent('connection', 'connected', 'connection');
      await connectionSub?.cancel();
      connectionSub = d.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected && mounted && identical(activeDevice,d)) {
          recordMotorEvent('connection', 'disconnected', 'connection');
          invalidate();
          setState(() {activeDevice = null; status = 'Verbindung getrennt; Motorzustand unbekannt.';});
        }
      });
      // Discover exact service/characteristic pairs before reading.
      final services = await d.discoverServices(subscribeToServicesChanged: false);
      if (!mounted) { await d.disconnect(); return; }
      setState(() {
        profileName = nameOf(r).isEmpty ? 'Unbenanntes Gerät' : nameOf(r);
        profile = services.map((s) => <String,dynamic>{
          'uuid': normalizeUuid(s.uuid.toString()),
          'apk_candidate': isCandidate(s.uuid.toString()),
          'characteristics': s.characteristics.map((c) => <String,dynamic>{
            'uuid': normalizeUuid(c.uuid.toString()),
            'apk_candidate': isCandidate(c.uuid.toString()),
            'read': c.properties.read,
            'write': c.properties.write,
            'write_without_response': c.properties.writeWithoutResponse,
            'notify': c.properties.notify,
            'indicate': c.properties.indicate,
          }).toList(),
        }).toList();
        status = 'Verbunden';
      });
      if (!identical(activeDevice, d)) throw StateError('Verbindung verloren');
      final found = <String, BluetoothCharacteristic>{};
      for (final entry in fields.entries) {
        final (service, uuid, _) = entry.value;
        final matches = services.where((s) => normalizeUuid(s.uuid.toString()) == service)
          .expand((s) => s.characteristics).where((c) => normalizeUuid(c.uuid.toString()) == uuid && c.properties.read).toList();
        if (matches.length != 1) throw StateError('Profil stimmt nicht überein: ${entry.key}');
        found[entry.key] = matches.single;
      }
      readable = found;
      for (final key in ['battery', 'charging', 'running', 'errorState', 'swing']) {
        final c = found[key]!;
        if (!(c.properties.notify || c.properties.indicate) || !identical(activeDevice, d)) continue;
        final epoch = generation;
        final sub = c.onValueReceived.listen((bytes) {
          if (!mounted || epoch != generation) return;
          final value = decodeValue(key, bytes);
          setState(() {
            if (key == 'errorState' && value != null) faultReported = value == '1';
            values[key] = value;
            sampled[key] = DateTime.now();
            recordMotorEvent(key, value, 'value stream');
            if (key == 'errorState' && value != '0') { motorPaused = false; countdown.invalidate(); }
            if (key == 'running' && value == '0') countdown.freeze();
            if (key == 'running' && value == '1' && !countdown.running) countdown.invalidate();
            if (key == 'running' && value == null) countdown.invalidate();
          });
        });
        notifySubs.add(sub);
        try {
          await c.setNotifyValue(true);
          if (epoch == generation) subscribed.add(key);
        } catch (_) {
          await sub.cancel();
          notifySubs.remove(sub);
        }
      }
      if (mounted && identical(activeDevice, d)) {
        await refresh();
        if (mounted && identical(activeDevice, d)) {
          if (developerMode) {
            await readDeviceInformation(services.expand((service) => normalizeUuid(service.uuid.toString()) == '0000180a-0000-1000-8000-00805f9b34fb' ? service.characteristics : <BluetoothCharacteristic>[]));
          }
          if (mounted && identical(activeDevice, d)) configurePoll();
        }
      }
    } catch (e) {
      try { await d.disconnect(); } catch (_) {}
      invalidate();
      if (mounted) setState(() => activeDevice = null);
      message(developerMode ? 'Verbindung fehlgeschlagen: $e' : 'Verbindung fehlgeschlagen. Bitte erneut versuchen.');
    } finally {
      if (mounted) setState(() {busy = false;});
    }
  }
  // Optional standard Device Information reads must not block profile support
  // when a device does not expose a field. No writes to this service.
  Future<void> readDeviceInformation(Iterable<BluetoothCharacteristic> characteristics) async {
    final epoch = generation;
    final info = <String, String>{};
    const ids = {'manufacturer': '2a29', 'model': '2a24', 'hardware': '2a27', 'firmware': '2a26'};
    for (final entry in ids.entries) {
      if (!mounted || epoch != generation || activeDevice == null) return;
      final matches = characteristics.where((c) => c.properties.read && normalizeUuid(c.uuid.toString()) == normalizeUuid(entry.value)).toList();
      if (matches.length != 1) continue;
      try {
        final bytes = await matches.single.read(timeout: 5);
        if (!mounted || epoch != generation || activeDevice == null) return;
        if (bytes.length > 128) continue;
        final value = utf8.decode(bytes).replaceAll('\u0000', '').trim();
        if (value.isNotEmpty && !value.codeUnits.any((n) => n < 32 || n == 127)) info[entry.key] = value;
      } catch (_) { /* Optional metadata; unavailable fields remain unknown. */ }
    }
    if (mounted && epoch == generation && activeDevice != null) setState(() => deviceInformation = info);
  }
  void invalidate() {
    generation++;
    deviceInformation = {};
    for (final sub in notifySubs) { unawaited(sub.cancel()); }
    notifySubs.clear();
    subscribed.clear();
    countdown.invalidate(); expiryChecked = false; displayTotal = null;
    motorTest = false; motorPaused = false; motorUncertain = true; motorStatus = '';
    lightDraft = false;
    writingLight = false;
    lightStatus = '';
    poll?.cancel(); poll = null;
    readable = {}; values = {}; sampled = {};
  }
  Future<void> disconnect() async {
    final d = activeDevice;
    recordMotorEvent('connection', 'manual disconnect requested', 'connection');
    invalidate();
    setState(() {activeDevice = null; busy = true; status = 'Trenne Verbindung …';});
    try { await d?.disconnect(); } catch (e) { message('Trennen fehlgeschlagen: $e'); }
    finally { if (mounted) setState(() {busy = false; status = 'Nicht verbunden; Motorzustand unbekannt.';}); }
  }
  Future<void> refresh() async {
    if (reading || writingLight || motorBusy || activeDevice == null || readable.isEmpty) return;
    reading = true;
    final epoch = generation;
    final next = <String, String?>{};
    final times = <String, DateTime>{};
    try {
      for (final entry in readable.entries.toList()) {
        if (!mounted || epoch != generation) return;
        final bytes = await entry.value.read(timeout: 5);
        next[entry.key] = decodeValue(entry.key, bytes);
        times[entry.key] = DateTime.now();
        if (epoch == generation) recordMotorEvent(entry.key, next[entry.key], 'read');
      }
      if (mounted && epoch == generation) setState(() {
        // Preserve notifications arriving after the corresponding read.
        for (final key in sampled.keys) {
          if (times[key] != null && sampled[key]!.isAfter(times[key]!)) {
            next[key] = values[key]; times[key] = sampled[key]!;
          }
        }
        if (next['errorState'] != null) faultReported = next['errorState'] == '1';
        values = next; sampled = times; status = 'Verbunden';
        motorUncertain = next['running'] == null || next['errorState'] == null;
        if (next['running'] == '1' || next['errorState'] != '0') motorPaused = false;
        syncCountdown();
        if (!lightDraft && next['rgb'] != null && next['brightness'] != null) {
          final rgb = next['rgb']!.split(',').map(int.parse).toList();
          demoHsv = HSVColor.fromColor(Color.fromARGB(255,rgb[0],rgb[1],rgb[2]));
          brightness = double.parse(next['brightness']!);
        }
      });
    } catch (e) {
      if (mounted && epoch == generation) setState(() {values = {}; sampled = {}; countdown.invalidate(); motorUncertain = true; status = 'Lesefehler; Motorzustand unbekannt: $e';});
    } finally { if (mounted) setState(() => reading = false); else reading = false; }
  }
  Future<void> writeLight(String rgb, String brightnessValue) async {
    if (!canWriteLight) return;
    final payloads = {'rgb': rgb, 'brightness': brightnessValue};
    // Validate both writes before changing either characteristic.
    for (final entry in payloads.entries) {
      final key = entry.key;
      final c = readable[key];
      if (!['rgb', 'brightness'].contains(key) || c == null || !c.properties.write ||
          decodeValue(key, ascii.encode(entry.value)) != entry.value) return;
    }
    final run = readable['running'];
    final error = readable['errorState'];
    if (run == null || error == null) return;
    final epoch = generation;
    String? pendingKey;
    int confirmed = 0;
    setState(() { writingLight = true; lightStatus = 'Übertrage …'; });
    try {
      for (final entry in payloads.entries) {
        if (!mounted || epoch != generation) return;
        final key = entry.key;
        final payload = entry.value;
        final c = readable[key]!;
        final bytes = ascii.encode(payload);
        // Recheck the device before EACH write, holding the same operation lock.
        final fault = decodeValue('errorState', await error.read(timeout: 5));
        if (!mounted || epoch != generation) return;
        setState(() {
          if (fault != null) faultReported = fault == '1';
          values['errorState'] = fault; sampled['errorState'] = DateTime.now();
        });
        if (fault != '0' || faultReported) throw StateError('Fehler gemeldet oder unbekannt');
        final running = decodeValue('running', await run.read(timeout: 5));
        if (!mounted || epoch != generation) return;
        setState(() { values['running'] = running; sampled['running'] = DateTime.now(); });
        if (running != '0' || current('errorState') != '0' || faultReported) throw StateError('Motor nicht als inaktiv und fehlerfrei gemeldet');
        pendingKey = key;
        await c.write(bytes, withoutResponse: false, timeout: 5);
        if (!mounted || epoch != generation) return;
        final actual = decodeValue(key, await c.read(timeout: 5));
        if (!mounted || epoch != generation) return;
        setState(() { values[key] = actual; sampled[key] = DateTime.now(); });
        pendingKey = null;
        if (actual != payload) throw StateError('Rückleseabweichung bei $key');
        confirmed++;
      }
      if (mounted && epoch == generation) setState(() {
        lightDraft = false;
        lightStatus = 'Farbe und Helligkeit übernommen';
      });
    } catch (e) {
      if (mounted && epoch == generation) setState(() {
        if (pendingKey != null) { values.remove(pendingKey); sampled.remove(pendingKey); }
        lightStatus = confirmed == 1
            ? 'Teilweise übernommen: Farbe bestätigt, Helligkeit nicht bestätigt. Bitte Motorwerte prüfen.'
            : 'Lichtänderung nicht vollständig bestätigt. Bitte Motorwerte prüfen.';
        if (developerMode) lightStatus += ' $e';
      });
    } finally {
      if (mounted && epoch == generation) setState(() => writingLight = false);
    }
  }

  void requireSession(int epoch) {
    if (!mounted || epoch != generation || activeDevice == null || !motorTest) {
      throw StateError('Testverbindung nicht mehr verfügbar');
    }
  }

  Future<String?> readMotorValue(int epoch, String key) async {
    requireSession(epoch);
    final c = readable[key];
    if (c == null) throw StateError('Characteristic fehlt: $key');
    final value = decodeValue(key, await c.read(timeout: 5));
    requireSession(epoch);
    setState(() {
      values[key] = value;
      sampled[key] = DateTime.now();
      if (key == 'errorState' && value != null) faultReported = value == '1';
      recordMotorEvent(key, value, 'targeted read');
    });
    return value;
  }

  Future<String?> writeMotorValue(int epoch, String key, String payload) async {
    requireSession(epoch);
    if (!['running', 'remaining', 'swing'].contains(key)) throw StateError('Schreiben nicht erlaubt');
    final c = readable[key];
    final bytes = ascii.encode(payload);
    if (c == null || !c.properties.write || decodeValue(key, bytes) != payload) throw StateError('Ungültiger Schreibbefehl');
    final n = int.parse(payload);
    if ((key == 'remaining' && (n < 60 || n > maxMinutes * 60)) ||
        (key == 'swing' && (n < minSwing || n > maxSwing))) throw RangeError('Testgrenze');
    if (!(key == 'running' && payload == '0')) {
      if (await readMotorValue(epoch, 'errorState') != '0' || faultReported) throw StateError('Fehlerstatus nicht frei');
    }
    requireSession(epoch);
    // onValueReceived includes read responses; before the write there is no
    // concurrent GATT read, so accept only matching post-write stream values.
    final response = Completer<String>();
    StreamSubscription<List<int>>? sub;
    if (subscribed.contains(key)) {
      sub = c.onValueReceived.listen((bytes) {
        if (epoch == generation && !response.isCompleted && decodeValue(key, bytes) == payload) response.complete(payload);
      });
    }
    try {
      await c.write(bytes, withoutResponse: false, timeout: 5);
      requireSession(epoch);
      recordMotorEvent(key, payload, 'write response');
      if (sub != null) {
        final notified = await response.future.timeout(const Duration(milliseconds: 700), onTimeout: () => '');
        requireSession(epoch);
        if (notified == payload && values[key] == payload) {
          recordMotorEvent(key, payload, 'matching value stream');
          return payload;
        }
      }
      return await readMotorValue(epoch, key);
    } finally {
      await sub?.cancel();
    }
  }

  Future<void> runMotor(String action) async {
    if (!motorReady || (action != 'stop' && action != 'pause' && !motorSettingsReady)) return;
    final epoch = generation;
    final commands = MotorCommands(read: (key) => readMotorValue(epoch, key), writeConfirmed: (key, payload) => writeMotorValue(epoch, key, payload));
    setState(() { motorBusy = true; motorStatus = 'Übertrage …'; });
    try {
      switch (action) {
        case 'start': await commands.startNew(swing: targetSwing, minutes: targetMinutes); break;
        case 'resume': await commands.resume(); break;
        case 'pause':
        case 'stop': await commands.stop(); await readMotorValue(epoch, 'remaining'); break;
        case 'swing': await commands.setSwing(targetSwing); break;
        case 'swingPlus':
        case 'swingMinus':
          final actual = int.tryParse(await readMotorValue(epoch, 'swing') ?? '');
          if (actual == null || actual < minSwing || actual > maxSwing) throw StateError('Schwingstärke unbekannt');
          final next = actual + (action == 'swingPlus' ? 1 : -1);
          if (next >= minSwing && next <= maxSwing) await commands.setSwing(next);
          break;
        case 'plus': await commands.changeRemaining(60); break;
        case 'minus': await commands.changeRemaining(-60); break;
        default: throw StateError('Unbekannte Aktion');
      }
      requireSession(epoch);
      setState(() {
        if (action == 'pause') motorPaused = values['running'] == '0' && values['errorState'] == '0' && !faultReported;
        if (['start','resume','stop'].contains(action)) motorPaused = false;
        motorUncertain = values['running'] == null || values['errorState'] == null;
        if (action == 'stop' && values['running'] == '0' && !faultReported && values['errorState'] == '0') { countdown.stop(); displayTotal = null; }
        else if (['start','resume','pause','plus','minus'].contains(action)) {
          if (action == 'start') displayTotal = targetMinutes * 60;
          if (action == 'plus' && displayTotal != null) displayTotal = (displayTotal! + 60).clamp(60, 7200).toInt();
          if (action == 'minus' && displayTotal != null) displayTotal = (displayTotal! - 60).clamp(60, 7200).toInt();
          syncCountdown();
        }
        if (['swing','swingPlus','swingMinus'].contains(action)) targetSwing = (int.tryParse(values['swing'] ?? '') ?? targetSwing).clamp(minSwing,maxSwing).toInt();
        motorStatus = 'Geräterückmeldung bestätigt';
      });
    } catch (e) {
      if (mounted && epoch == generation) setState(() {
        motorUncertain = true; motorPaused = false; countdown.invalidate();
        values.remove('running'); sampled.remove('running');
        motorStatus = 'Befehl nicht vollständig bestätigt: $e. Motorzustand unbekannt. Physisch prüfen; ggf. ausschalten.';
      });
    } finally {
      if (mounted) setState(() => motorBusy = false);
    }
  }

  String? current(String key) {
    final time = sampled[key];
    if (activeDevice == null || time == null) return null;
    if (pollingEnabled && DateTime.now().difference(time) > const Duration(seconds: 12)) return null;
    // In event mode this is a last-received value, never a proof of current state.
    return values[key];
  }
  List<Widget> liveWidgets() {
    final motor = MotorSnapshot.fromValues(current);
    final known = !motorUncertain && !faultReported && motor.errorState == MotorErrorState.clear && motor.activity != MotorActivity.unknown;
    final idle = known && motor.activity == MotorActivity.inactive && !motorPaused && !motorBusy;
    final active = motor.activity == MotorActivity.active;
    final session = active || motorPaused;
    final shown = !known ? null : idle ? targetMinutes * 60 : countdown.remaining;
    final total = idle ? targetMinutes * 60 : displayTotal ?? motor.total;
    final fraction = shown != null && total != null && total > 0 ? (shown / total).clamp(0.0,1.0).toDouble() : 0.0;
    final canAdjust = motorSettingsReady && known;
    final error = Theme.of(context).colorScheme.error;
    return [
      DeviceStatusBar(
        deviceName: profileName ?? 'Pure',
        battery: int.tryParse(current('battery') ?? ''),
        mainsAtStartup: current('charging') == '1' ? true : current('charging') == '0' ? false : null,
        connected: activeDevice != null && !busy,
      ),
      const Text('Experimenteller Betrieb · nur ohne Baby und unter Aufsicht', textAlign: TextAlign.center),
      if (motor.errorState == MotorErrorState.reported || faultReported)
        Card(color: Theme.of(context).colorScheme.errorContainer, child: ListTile(
          leading: Icon(Icons.error_outline, color: error),
          title: const Text('Ein Fehler ist aufgetreten'),
          subtitle: Text(motor.errorState == MotorErrorState.reported ? 'Motor überprüfen und Hinweise der Original-Bedienungsanleitung beachten. Kein automatischer Neustart.' : 'Zuletzt wurde ein Fehler gemeldet. Aktueller Status nicht bestätigt.'),
        ))
      else if (!known && !busy)
        notice('Motor- oder Fehlerstatus nicht eindeutig bestätigt. Physisch prüfen und Werte neu lesen.'),
      const SizedBox(height: 16),
      TimerRing(fraction: fraction, time: shown == null ? '—' : formatDuration(shown),
        label: idle ? 'Gewählte Laufzeit' : countdown.running ? 'Restlaufzeit (geschätzt)' : 'Restlaufzeit',
        stateLabel: motorBusy ? 'Übertrage …' : active ? 'Aktiv gemeldet' : !known ? 'Zustand unbekannt' : motorPaused ? 'Pausiert' : 'Inaktiv gemeldet'),
      const SizedBox(height: 20),
      if (motorTest) ...[
        if (idle) ...[
          InitialDurationSlider(key: const Key('setup-time'),
            minutes: targetMinutes, minimum: minMinutes, maximum: maxMinutes,
            onChanged: canAdjust ? (v) => setState(() => targetMinutes = v) : null),
          ValueStepper(key: const Key('setup-swing'), label: 'Schwingstärke', value: '$targetSwing', decrementLabel: 'Startstärke reduzieren', incrementLabel: 'Startstärke erhöhen',
            onDecrease: canAdjust && targetSwing > minSwing ? () => setState(() => targetSwing--) : null,
            onIncrease: canAdjust && targetSwing < maxSwing ? () => setState(() => targetSwing++) : null),
        ] else if (session) ...[
          ValueStepper(key: const Key('session-time'), label: 'Restlaufzeit', value: '± 1 min', decrementLabel: 'Restzeit um eine Minute reduzieren', incrementLabel: 'Restzeit um eine Minute erhöhen',
            onDecrease: canAdjust && shown != null && shown >= 120 ? () => runMotor('minus') : null,
            onIncrease: canAdjust && shown != null && shown <= maxMinutes * 60 - 60 ? () => runMotor('plus') : null),
          ValueStepper(key: const Key('session-swing'), label: 'Schwingstärke', value: '${motor.swing ?? "—"}', decrementLabel: 'Schwingstärke reduzieren', incrementLabel: 'Schwingstärke erhöhen',
            onDecrease: canAdjust && motor.swing != null && motor.swing! > minSwing ? () => runMotor('swingMinus') : null,
            onIncrease: canAdjust && motor.swing != null && motor.swing! < maxSwing ? () => runMotor('swingPlus') : null),
        ],
        const SizedBox(height: 12),
        if (active || motorPaused) Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: motorReady ? () => runMotor('stop') : null, icon: const Icon(Icons.stop), label: const Text('Stopp'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(onPressed: active ? (motorReady ? () => runMotor('pause') : null) : canAdjust && motor.activity == MotorActivity.inactive ? () => runMotor('resume') : null,
            icon: Icon(active ? Icons.pause : Icons.play_arrow), label: Text(active ? 'Pause' : 'Fortsetzen'))),
        ]) else if (known && motor.activity == MotorActivity.inactive && !motorBusy)
          FilledButton.icon(onPressed: canAdjust ? () => runMotor('start') : null, icon: const Icon(Icons.play_arrow), label: const Text('Start'))
        else ...[
          OutlinedButton.icon(onPressed: motorReady ? () => runMotor('stop') : null, icon: const Icon(Icons.stop), label: const Text('Stopp')),
          const Text('Bei unklarem Motorzustand den Motor physisch prüfen; ggf. ausschalten.'),
        ],
        if (motorBusy) const LinearProgressIndicator(),
        if (motorUncertain || developerMode) Text(motorStatus),
      ] else FilledButton.tonal(onPressed: busy || reading || writingLight || motorBusy ? null : () => enableMotorTest(true), child: const Text('Motor-Testmodus aktivieren')),
      if (!known || developerMode) FilledButton.tonal(onPressed: reading || motorBusy || writingLight || busy ? null : refresh, child: const Text('Werte aktualisieren')),
      if (developerMode) Text('Ereignismodus: zuletzt empfangene Werte · $status'),
    ];
  }
  Future<void> copyProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Diagnosedaten kopieren?'),
        content: const Text(
          'Der Export enthält den Bluetooth-Gerätenamen, Hersteller-/Modell-/Firmwareangaben (soweit verfügbar), '
          'GATT-Profil, aktuelle Messwerte und zeitgestempelte Ereignisse. Beim Kopieren werden die Daten in die '
          'Zwischenablage des Geräts gelegt. Prüfe den Inhalt vor dem Teilen und entferne nicht benötigte Angaben.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Kopieren')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final data = const JsonEncoder.withIndent('  ').convert({
      'schema': 5, 'source': 'P&C Steuerung v0.7.0', 'device_name': profileName, 'device_information': deviceInformation,
      'mode': motorTest ? 'experimental motor test' : 'diagnosis and LED', 'polling': pollingEnabled, 'subscriptions': subscribed.toList(), 'motor_events': motorEvents, 'services': profile, 'values': values, 'sampled': sampled.map((k,v) => MapEntry(k,v.toIso8601String())),
    });
    await Clipboard.setData(ClipboardData(text: data));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diagnosedaten in die Zwischenablage kopiert. Vor dem Teilen prüfen.')));
  }
  void adjustTimer(int delta) {
    setState(() { minutes = (minutes + delta).clamp(minMinutes, maxMinutes).toInt(); if (demoRunning || demoPaused) seconds = (seconds + delta * 60).clamp(0, maxMinutes * 60).toInt(); });
  }
  void toggleDemo() {
    setState(() {
      if (demoRunning) { demoTimer?.cancel(); demoPaused = true; return; }
      if (!demoPaused || seconds == 0) seconds = minutes * 60;
      demoPaused = false;
      demoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) { timer.cancel(); return; }
        setState(() { if (seconds > 0) seconds--; if (seconds == 0) timer.cancel(); });
      });
    });
  }
  @override
  void dispose() {
    freshnessTimer?.cancel(); invalidate(); demoTimer?.cancel(); scanSub?.cancel(); adapterSub?.cancel(); scanningSub?.cancel(); connectionSub?.cancel();
    FlutterBluePlus.stopScan().catchError((Object _) {});
    activeDevice?.disconnect().catchError((Object _) {});
    super.dispose();
  }
  Widget notice(String text) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(text)));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(['Wiege','Licht','Einstellungen'][tab])),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: tab == 0 ? (activeDevice != null ? liveWidgets() : demoMode && developerMode ? demoWidgets() : disconnectedWidgets()) : tab == 1 ? colorWidgets() : settingsWidgets())),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.child_care), label: 'Wiege'),
      NavigationDestination(icon: Icon(Icons.palette_outlined), label: 'Licht'),
      NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Einstellungen'),
    ]),
  );
  List<Widget> disconnectedWidgets() => [
    const SizedBox(height: 32),
    const Icon(Icons.bluetooth_searching, size: 72),
    Center(child: Text(hadConnection ? 'Verbindung getrennt' : 'Keine Wiege verbunden', style: Theme.of(context).textTheme.headlineSmall)),
    if (hadConnection) notice('Tatsächlicher Motorzustand unbekannt. Die App kann den Motor nicht stoppen.'),
    if (faultReported) notice('Zuletzt wurde ein Motorfehler gemeldet; aktueller Fehlerstatus unbekannt.'),
    FilledButton(onPressed: () => setState(() => tab = 2), child: const Text('Geräte öffnen')),
    if (developerMode) OutlinedButton(onPressed: () => setState(() => demoMode = true), child: const Text('Lokale Demo öffnen')),
  ];
  List<Widget> demoWidgets() => [
    notice('DEMO – alle Werte simuliert, keine Motorverbindung.'),
    TextButton(onPressed: () => setState(() { demoMode = false; demoTimer?.cancel(); demoPaused = false; seconds = 0; }), child: const Text('Demo verlassen')),
    const SizedBox(height: 18),
    Icon(Icons.bedtime_outlined, size: 78, color: Theme.of(context).colorScheme.primary),
    Center(child: Text(demoRunning ? 'Simulation läuft' : demoPaused ? 'Simulation pausiert' : 'Simulation steht')),
    Center(child: Text(clock, style: Theme.of(context).textTheme.displayMedium)),
    const SizedBox(height: 24),
    Text('Schwingstärke · Demo ${level.round()}', style: Theme.of(context).textTheme.titleMedium),
    Slider(value: level, min: minSwing.toDouble(), max: maxSwing.toDouble(), divisions: maxSwing - minSwing, label: '${level.round()}', onChanged: (v) => setState(() => level = v)),
    const Text('Laufzeit · Demo'),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(onPressed: minutes <= minMinutes || ((demoRunning || demoPaused) && seconds <= 60) ? null : () => adjustTimer(-1), icon: const Icon(Icons.remove)),
      Text('$minutes min'),
      IconButton(onPressed: minutes >= maxMinutes ? null : () => adjustTimer(1), icon: const Icon(Icons.add)),
    ]),
    OutlinedButton.icon(onPressed: () => setState(() => tab = 1), icon: const Icon(Icons.palette_outlined), label: const Text('Beleuchtung einstellen · Demo')),
    const SizedBox(height: 24),
    FilledButton.icon(onPressed: toggleDemo, icon: Icon(demoRunning ? Icons.pause : Icons.play_arrow), label: Text(demoRunning ? 'Demo pausieren' : demoPaused ? 'Demo fortsetzen' : 'Demo starten')),
    OutlinedButton(onPressed: () => setState(() { demoTimer?.cancel(); demoPaused = false; seconds = 0; }), child: const Text('Demo stoppen')),
    const SizedBox(height: 8),
    const OutlinedButton(onPressed: null, child: Text('Echte Motorsteuerung nicht verfügbar')),
  ];
  List<Widget> colorWidgets() {
    final c = demoHsv.toColor();
    final p = brightness.round();
    // Preview shows the selected HSV color independently of LED brightness.
    final preview = c;
    final liveRgb = current('rgb');

    return [
      if (activeDevice == null && !demoMode) ...[
        const Icon(Icons.lightbulb_outline, size: 64),
        notice('Verbinde zuerst deine Wiege, um das Licht einzustellen.'),
        FilledButton(onPressed: () => setState(() => tab = 2), child: const Text('Gerät verbinden')),
      ] else ...[
      if (activeDevice == null) notice('DEMO – keine Übertragung.'),
      if (activeDevice != null && !canWriteLight && !writingLight) const Text('Lichtänderungen nur bei inaktiv gemeldetem Motor ohne Fehler und bekannten Lichtwerten.'),
      if (developerMode && activeDevice != null) Text('RGB ${liveRgb ?? "—"} · Helligkeit ${current("brightness") ?? "—"} %'),
      Text('Lichtfarbe', style: Theme.of(context).textTheme.titleLarge),
      if (activeDevice == null || canWriteLight) PureColorPicker(value: demoHsv, onChanged: (v) => setState(() { demoHsv = v; lightDraft = true; })),
      if (activeDevice == null || canWriteLight) Row(children: [const Icon(Icons.wb_sunny_outlined), Expanded(child: Slider(value: brightness, min: 0, max: 100, divisions: 100, onChanged: writingLight ? null : (v) => setState(() { brightness = v; lightDraft = true; }))), Text('$p %')]),
      Container(height: 56, decoration: BoxDecoration(color: preview, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).colorScheme.outline))),
      const SizedBox(height: 12),
      if (developerMode) Text('RGB-Auswahl: ${c.red},${c.green},${c.blue}'),
      if (activeDevice != null) ...[
        FilledButton(onPressed: canWriteLight ? () => writeLight('${c.red},${c.green},${c.blue}', '$p') : null, child: const Text('Licht übernehmen')),
        if (writingLight) const LinearProgressIndicator(),
        if (!writingLight && lightStatus.isNotEmpty) Text(lightStatus),
        if (developerMode || !canWriteLight || lightStatus.startsWith('Teilweise') || lightStatus.startsWith('Lichtänderung'))
          OutlinedButton(onPressed: writingLight || reading || busy || motorBusy ? null : () { setState(() => lightDraft = false); refresh(); }, child: const Text('Motorwerte übernehmen')),
      ],
      ],
    ];
  }
  List<Widget> deviceWidgets() => [
    Text('Bluetooth-Gerät', style: Theme.of(context).textTheme.titleLarge),
    Text(activeDevice != null ? 'Verbunden mit ${profileName ?? "Pure"}' : status),
    if (developerMode) Text('Bluetooth: ${adapter.name}'),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: busy || (adapter != BluetoothAdapterState.on && adapter != BluetoothAdapterState.unknown) ? null : scan, icon: const Icon(Icons.bluetooth_searching), label: Text(scanning ? 'Suche stoppen' : 'Geräte suchen')),
    if (activeDevice != null) OutlinedButton(onPressed: busy || motorBusy || writingLight ? null : disconnect, child: const Text('Trennen')),
    if (busy || scanning) const LinearProgressIndicator(),
    if (activeDevice == null && results.isNotEmpty) ...[
      const SizedBox(height: 8),
      Row(children: [
        const Icon(Icons.sort),
        const SizedBox(width: 8),
        const Text('Sortieren nach'),
        const SizedBox(width: 12),
        Expanded(child: DropdownButton<String>(isExpanded: true, value: deviceSort, items: const [
          DropdownMenuItem(value: 'pure', child: Text('Pure zuerst')),
          DropdownMenuItem(value: 'name', child: Text('Name (A–Z)')),
          DropdownMenuItem(value: 'signal', child: Text('Signalstärke')),
        ], onChanged: (v) { if (v != null) setState(() => deviceSort = v); })),
      ]),
    ],
    for (final r in activeDevice == null ? sortedDevices : <ScanResult>[]) ListTile(
      leading: Icon(isPureCandidate(r) ? Icons.child_care : Icons.bluetooth, color: isPureCandidate(r) ? Theme.of(context).colorScheme.primary : null),
      title: Text(nameOf(r).isEmpty ? 'Unbenanntes Gerät' : nameOf(r)),
      subtitle: developerMode ? Text('${r.rssi} dBm') : isPureCandidate(r) ? const Text('Mögliches Pure-Gerät') : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: busy || activeDevice != null ? null : () => inspect(r),
    ),
  ];
  List<Widget> diagnosticProfileWidgets() => [
    if (profile.isNotEmpty) ...[
      const Divider(),
      Text('Erfasste Dienste – $profileName', style: Theme.of(context).textTheme.titleMedium),
      FilledButton.tonalIcon(onPressed: copyProfile, icon: const Icon(Icons.copy), label: const Text('Diagnose-JSON kopieren')),
      for (final service in profile) ExpansionTile(
        title: Text(service['uuid'] as String, style: const TextStyle(fontSize: 13)),
        subtitle: Text(service['apk_candidate'] == true ? 'APK-Kandidat' : 'Nicht zugeordnet'),
        children: [for (final c in (service['characteristics'] as List)) ListTile(
          title: Text(c['uuid'] as String, style: const TextStyle(fontSize: 12)),
          subtitle: Text(['read','write','write_without_response','notify','indicate'].where((key) => c[key] == true).join(' · ') + (c['apk_candidate'] == true ? '\nAPK-Kandidat' : '')),
        )],
      ),
    ],
  ];
  List<Widget> settingsWidgets() => [
    ...deviceWidgets(),
    if (activeDevice != null) ...[
      const Divider(),
      Text('Geräteinformationen', style: Theme.of(context).textTheme.titleLarge),
      for (final entry in const {'manufacturer': 'Hersteller', 'model': 'Modell', 'hardware': 'Hardware-Revision', 'firmware': 'Firmware-Version'}.entries)
        ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(entry.value), trailing: Text(deviceInformation[entry.key] ?? '—')),
    ],
    const Divider(),
    SwitchListTile(title: const Text('Motor-Testmodus'), subtitle: const Text('Nur für beaufsichtigte Tests ohne Baby; nach Trennung erneut bestätigen.'), value: motorTest, onChanged: activeDevice == null || busy || motorBusy || reading || writingLight || (motorTest && (current('running') != '0' || motorPaused || motorUncertain)) ? null : enableMotorTest),
    SwitchListTile(title: const Text('Entwicklermodus'), subtitle: const Text('Technische Diagnose und Simulation anzeigen'), value: developerMode, onChanged: (v) => setState(() { developerMode = v; if (!v) { demoMode = false; demoTimer?.cancel(); demoPaused = false; seconds = 0; } })),
    if (developerMode) ...[
    SwitchListTile(title: const Text('Regelmäßiges Polling'), subtitle: const Text('Aus: automatische Meldungen und gezielte Leseabfragen.'), value: pollingEnabled, onChanged: busy || motorBusy ? null : (v) { setState(() => pollingEnabled = v); configurePoll(); }),
    if (activeDevice == null) OutlinedButton(onPressed: () => setState(() { demoMode = true; tab = 0; }), child: const Text('Lokale Demo öffnen')),
    Text('Aktive Notify-Abonnements: ${subscribed.join(", ")}'),
    const Text('ASCII-Lesewerte, Timer in Sekunden, RGB und Helligkeit. Experimentelle Motorbefehle nur im Testmodus.'),
    for (final field in fields.entries) ListTile(dense: true, title: Text(field.value.$3), subtitle: Text(field.value.$2), trailing: Text(current(field.key) ?? '—')),
    ...diagnosticProfileWidgets(),
    ],
    const Divider(),
    const ListTile(title: Text('Über die App'), subtitle: Text('P&C Steuerung · v0.7.0\nUnabhängiges Forschungs- und Entwicklungsprojekt. Experimenteller Prototyp ohne Herstellerfreigabe oder Sicherheitsprüfung. Nur beaufsichtigt an leerer Wiege testen; nicht mit einem Baby verwenden.')),
  ];
}
