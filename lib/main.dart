import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'protocol.dart';
import 'motor_state.dart';
import 'color_picker.dart';

void main() => runApp(const PureApp());

class PureApp extends StatelessWidget {
  const PureApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Pure Wiegensteuerung',
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xff486a60)),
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
  BluetoothDevice? activeDevice;
  List<Map<String, dynamic>> profile = [];
  String? profileName;
  StreamSubscription<List<ScanResult>>? scanSub;
  StreamSubscription<BluetoothAdapterState>? adapterSub;
  StreamSubscription<bool>? scanningSub;
  StreamSubscription<BluetoothConnectionState>? connectionSub;

  Map<String, BluetoothCharacteristic> readable = {};
  Map<String, String?> values = {};
  Map<String, DateTime> sampled = {};
  Timer? poll;
  bool reading = false;
  bool writingLight = false;
  bool lightDraft = false;
  String lightStatus = '';
  final notifySubs = <StreamSubscription<List<int>>>[];
  bool get canWriteLight => activeDevice != null && !busy && !reading && !writingLight && current('running') == '0' && current('errorState') == '0' && current('rgb') != null && current('brightness') != null;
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
    freshnessTimer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted && activeDevice != null) setState(() {}); });
    adapterSub = FlutterBluePlus.adapterState.listen((value) {
      if (mounted) setState(() => adapter = value);
    }, onError: (Object e) => message('Bluetooth: $e'));
    scanSub = FlutterBluePlus.scanResults.listen((value) {
      if (mounted) setState(() => results = [...value]..sort((a,b) => score(b).compareTo(score(a))));
    }, onError: (Object e) => message('Suche: $e'));
    scanningSub = FlutterBluePlus.isScanning.listen((value) {
      if (mounted) setState(() => scanning = value);
    });
  }

  String nameOf(ScanResult r) => r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName;
  int score(ScanResult r) {
    final name = nameOf(r).toLowerCase();
    final match = r.advertisementData.serviceUuids.any((id) => isCandidate(id.toString()));
    return (name.contains('pauli') || name.contains('pure') ? 10000 : 0) + (match ? 5000 : 0) + r.rssi;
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
      title: const Text('Diagnoseverbindung'),
      content: const Text('Nur mit leerer Wiege und unter Aufsicht. Original-App vorher schließen bzw. Verbindung trennen. Ist dies euer Pure-Motor? Es werden keine Motorbefehle gesendet.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Bestätigen'))],
    ));
    if (!mounted || confirmed != true || busy || reading || activeDevice != null) return;
    setState(() {busy = true; profile = []; profileName = null; status = 'Verbinde …';});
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
        status = '${profile.length} Dienste gefunden. Keine Steuerbefehle gesendet.';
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
      await refresh();
      for (final key in ['battery', 'charging', 'running', 'errorState']) {
        final c = found[key]!;
        if (!c.properties.notify || !identical(activeDevice, d)) continue;
        final epoch = generation;
        final sub = c.onValueReceived.listen((bytes) {
          if (!mounted || epoch != generation) return;
          final value = decodeValue(key, bytes);
          setState(() {
            if (key == 'errorState' && value != null) faultReported = value == '1';
            values[key] = value;
            sampled[key] = DateTime.now();
            recordMotorEvent(key, value, 'value stream');
          });
        });
        notifySubs.add(sub);
        try { await c.setNotifyValue(true); } catch (_) {
          await sub.cancel();
          notifySubs.remove(sub);
        }
      }
      if (mounted && identical(activeDevice, d)) {
        poll = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
      }
    } catch (e) {
      try { await d.disconnect(); } catch (_) {}
      invalidate();
      if (mounted) setState(() => activeDevice = null);
      message('Diagnose fehlgeschlagen: $e');
    } finally {
      if (mounted) setState(() {busy = false;});
    }
  }
  void invalidate() {
    generation++;
    for (final sub in notifySubs) { unawaited(sub.cancel()); }
    notifySubs.clear();
    lightDraft = false;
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
    if (reading || writingLight || activeDevice == null || readable.isEmpty) return;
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
        values = next; sampled = times; status = 'Diagnose · aktualisiert';
        if (!lightDraft && next['rgb'] != null && next['brightness'] != null) {
          final rgb = next['rgb']!.split(',').map(int.parse).toList();
          demoHsv = HSVColor.fromColor(Color.fromARGB(255,rgb[0],rgb[1],rgb[2]));
          brightness = double.parse(next['brightness']!);
        }
      });
    } catch (e) {
      if (mounted && epoch == generation) setState(() {values = {}; sampled = {}; status = 'Lesefehler; Motorzustand unbekannt: $e';});
    } finally { reading = false; }
  }
  Future<void> writeLight(String key, String payload) async {
    if (!canWriteLight || !['rgb', 'brightness'].contains(key)) return;
    final c = readable[key];
    final run = readable['running'];
    final bytes = ascii.encode(payload);
    if (c == null || run == null || !c.properties.write || decodeValue(key, bytes) != payload) return;
    final epoch = generation;
    setState(() { writingLight = true; lightStatus = 'Übertrage …'; });
    try {
      final error = readable['errorState'];
      if (error == null) throw StateError('Fehlerstatus unbekannt');
      final fault = decodeValue('errorState', await error.read(timeout: 5));
      if (!mounted || epoch != generation) return;
      setState(() {
        if (fault != null) faultReported = fault == '1';
        values['errorState'] = fault; sampled['errorState'] = DateTime.now();
      });
      if (fault != '0') throw StateError('Fehler gemeldet oder unbekannt');
      final running = decodeValue('running', await run.read(timeout: 5));
      if (!mounted || epoch != generation) return;
      if (running != '0' || current('errorState') != '0') throw StateError('Motor nicht als inaktiv und fehlerfrei gemeldet');
      await c.write(bytes, withoutResponse: false, timeout: 5);
      if (!mounted || epoch != generation) return;
      final actual = decodeValue(key, await c.read(timeout: 5));
      if (!mounted || epoch != generation) return;
      setState(() {
        values[key] = actual; sampled[key] = DateTime.now();
        lightStatus = actual == payload ? 'Rücklesen bestätigt: $actual' : 'Abweichung: ${actual ?? "unbekannt"}';
      });
    } catch (e) {
      if (mounted && epoch == generation) setState(() {
        values.remove(key); sampled.remove(key);
        lightStatus = 'Schreibstatus unbekannt: $e. Kein automatischer Wiederholungsversuch.';
      });
    } finally {
      if (mounted) setState(() => writingLight = false);
    }
  }
  String? current(String key) {
    final time = sampled[key];
    if (activeDevice == null || time == null || DateTime.now().difference(time) > const Duration(seconds: 12)) return null;
    return values[key];
  }
  String durationText(String key) {
    final n = int.tryParse(current(key) ?? '');
    return n == null ? '—' : formatDuration(n);
  }
  List<Widget> liveWidgets() {
    final motor = MotorSnapshot.fromValues(current);
    final fraction = motor.fraction ?? 0.0;
    final error = Theme.of(context).colorScheme.error;
    return [
      notice('LIVE-DIAGNOSE · Motorsteuerung gesperrt. LED-Test separat. Keine Sicherheitsüberwachung.'),
      ListTile(leading: const Icon(Icons.bluetooth), title: Text(profileName ?? 'Pure'), subtitle: Text(status), trailing: Text('${current('battery') ?? '—'} %')),
      if (motor.errorState == MotorErrorState.reported || faultReported)
        Card(color: Theme.of(context).colorScheme.errorContainer, child: ListTile(
          leading: Icon(Icons.error_outline, color: error),
          title: const Text('Ein Fehler ist aufgetreten'),
          subtitle: Text(motor.errorState == MotorErrorState.reported ? 'Motor meldet einen Fehler. Federwiege überprüfen und Hinweise der Original-Bedienungsanleitung beachten. Kein automatischer Neustart.' : 'Zuletzt wurde ein Fehler gemeldet. Aktueller Fehlerstatus nicht bestätigt.'),
        ))
      else if (motor.errorState == MotorErrorState.unknown)
        notice('Fehlerstatus unbekannt. Motorbefehle gesperrt.')
      else
        const ListTile(leading: Icon(Icons.info_outline), title: Text('Kein Fehler gemeldet')),
      Center(child: SizedBox(width: 230, height: 230, child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(child: CircularProgressIndicator(value: fraction, strokeWidth: 12, backgroundColor: Colors.grey.shade200, color: const Color(0xffed809b))),
        Column(mainAxisSize: MainAxisSize.min, children: [Text(durationText('remaining'), style: Theme.of(context).textTheme.displayMedium), Text('von ${durationText('total')}'), Text(motor.label)]),
      ]))),
      ListTile(title: const Text('Schwingstärke'), trailing: Text(current('swing') ?? '—')),
      ListTile(title: const Text('Ladeindikator (vermutet)'), trailing: Text(current('charging') == '1' ? '1 · Netz/Laden?' : current('charging') ?? '—')),
      if (!motor.timerConsistent) notice('Timerwerte fehlen oder sind widersprüchlich.'),
      const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [OutlinedButton(onPressed: null, child: Text('Start')), OutlinedButton(onPressed: null, child: Text('Pause')), OutlinedButton(onPressed: null, child: Text('Stopp'))]),
      Text(motor.startStatusClear && !faultReported ? 'Motorbefehle gesperrt: technische Sicherheitsprüfung und Schreibprotokoll noch nicht freigegeben.' : 'Start gesperrt: Aktivität oder Fehlerstatus nicht eindeutig freigegeben.'),
      FilledButton.tonal(onPressed: reading ? null : refresh, child: const Text('Werte aktualisieren')),
      OutlinedButton(onPressed: disconnect, child: const Text('Verbindung trennen')),
    ];
  }
  Future<void> copyProfile() async {
    final data = const JsonEncoder.withIndent('  ').convert({
      'schema': 4, 'source': 'Pure Diagnose v0.6', 'device_name': profileName,
      'mode': 'GATT read + experimental lighting only', 'motor_events': motorEvents, 'services': profile, 'values': values, 'sampled': sampled.map((k,v) => MapEntry(k,v.toIso8601String())),
    });
    await Clipboard.setData(ClipboardData(text: data));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diagnose kopiert. In Chat einfügen.')));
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
    appBar: AppBar(title: const Text('Pure Wiegensteuerung'), actions: const [Padding(padding: EdgeInsets.all(16), child: Text('v0.6'))]),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: tab == 0 ? (activeDevice != null ? liveWidgets() : hadConnection ? disconnectedWidgets() : demoWidgets()) : tab == 1 ? colorWidgets() : tab == 2 ? deviceWidgets() : infoWidgets())),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.child_care), label: 'Wiege'),
      NavigationDestination(icon: Icon(Icons.palette_outlined), label: 'Farbe'),
      NavigationDestination(icon: Icon(Icons.bluetooth), label: 'Geräte'),
      NavigationDestination(icon: Icon(Icons.info_outline), label: 'Info'),
    ]),
  );
  List<Widget> disconnectedWidgets() => [
    notice('Verbindung verloren oder getrennt. Tatsächlicher Motorzustand unbekannt. Die App kann den Motor nicht stoppen.'),
    if (faultReported) notice('Zuletzt wurde ein Motorfehler gemeldet; aktueller Fehlerstatus unbekannt.'),
    FilledButton(onPressed: () => setState(() => tab = 2), child: const Text('Geräte öffnen')),
    OutlinedButton(onPressed: () => setState(() => hadConnection = false), child: const Text('Zur lokalen Demo wechseln')),
  ];
  List<Widget> demoWidgets() => [
    notice('DEMO – Motorsteuerung gesperrt. Alle Werte auf dieser Seite sind simuliert; keine Verbindung zu einem Motor.'),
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
    final preview = Color.fromARGB(255, (c.red * p / 100).round(), (c.green * p / 100).round(), (c.blue * p / 100).round());
    final liveRgb = current('rgb');
    final channels = liveRgb?.split(',').map(int.parse).toList();
    return [
      if (activeDevice != null) ...[
        notice('Motorwerte (Rücklesen): RGB ${liveRgb ?? '—'} · Helligkeit ${current('brightness') ?? '—'} %'),
        if (channels != null) Container(height: 60, color: Color.fromARGB(255, channels[0], channels[1], channels[2])),
        const Divider(),
      ],
      notice(activeDevice == null ? 'DEMO – keine Übertragung.' : 'LED-Test ausschließlich an leerer Wiege. Auswahl lokal; Übertragung nur über die jeweiligen Senden-Tasten.'),
      PureColorPicker(value: demoHsv, onChanged: (v) => setState(() { demoHsv = v; lightDraft = true; })),
      Row(children: [const Icon(Icons.wb_sunny_outlined), Expanded(child: Slider(value: brightness, min: 0, max: 100, divisions: 100, onChanged: writingLight ? null : (v) => setState(() { brightness = v; lightDraft = true; }))), Text('$p %')]),
      Container(height: 56, decoration: BoxDecoration(color: preview, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).colorScheme.outline))),
      const SizedBox(height: 12),
      Text('RGB-Demowert: ${c.red},${c.green},${c.blue}'),
      Text('Helligkeit als Prozentwert: $p'),
      const Text('Messungen stützen ASCII-Prozentwerte.'),
      if (activeDevice != null) ...[
        FilledButton(onPressed: canWriteLight ? () => writeLight('rgb', '${c.red},${c.green},${c.blue}') : null, child: const Text('Farbe senden')),
        FilledButton(onPressed: canWriteLight ? () => writeLight('brightness', '$p') : null, child: const Text('Helligkeit senden')),
        OutlinedButton(onPressed: writingLight ? null : () { setState(() => lightDraft = false); refresh(); }, child: const Text('Motorwerte übernehmen')),
        Text(lightStatus),
      ],
    ];
  }
  List<Widget> deviceWidgets() => [
    notice('Diagnosemodus – Geräte finden und bekannte GATT-Werte lesen. Ausschließlich mit leerer Wiege testen.'),
    Text('Bluetooth: ${adapter.name}'),
    Text(status),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: busy || (adapter != BluetoothAdapterState.on && adapter != BluetoothAdapterState.unknown) ? null : scan, icon: const Icon(Icons.bluetooth_searching), label: Text(scanning ? 'Suche stoppen' : 'Geräte suchen')),
    if (activeDevice != null) OutlinedButton(onPressed: busy ? null : disconnect, child: const Text('Trennen')),
    if (busy || scanning) const LinearProgressIndicator(),
    for (final r in results) ListTile(
      leading: const Icon(Icons.bluetooth),
      title: Text(nameOf(r).isEmpty ? 'Unbenanntes Gerät' : nameOf(r)),
      subtitle: Text('${r.rssi} dBm · ${r.advertisementData.serviceUuids.any((id) => isCandidate(id.toString())) ? 'UUID-Kandidat gefunden' : 'Keine UUID-Übereinstimmung in Werbung'}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: busy || activeDevice != null ? null : () => inspect(r),
    ),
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
  List<Widget> infoWidgets() => [
    Text('Technischer Stand', style: Theme.of(context).textTheme.headlineSmall),
    const Text('Lokaler Prototyp ohne Konto oder Server. Kein Herstellerprodukt. Kein Ersatz für die Originalsteuerung.'),
    const SizedBox(height: 12),
    const Text('5 individuelle Services, 10 Characteristics aus nRF Connect. Lesemapping beobachtet.'),
    const Text('ASCII-Lesewerte, Timer in Sekunden, RGB und Helligkeit. Nur experimentelle LED-Schreibbefehle; Motorbefehle gesperrt.'),
    for (final field in fields.entries) ListTile(dense: true, title: Text(field.value.$3), subtitle: Text(field.value.$2), trailing: Text(current(field.key) ?? '—')),
    const Text('Keine Motorbefehle, keine automatische Wiederverbindung, keine Firmware-Änderung. Vor realer Nutzung müssen Protokoll und Sicherheitsverhalten unabhängig geprüft werden.'),
  ];
}
