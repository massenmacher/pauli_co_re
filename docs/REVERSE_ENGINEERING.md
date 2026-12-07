# Reverse Engineering – Pauli & CO pure

Stand 2026-12-07. Dokumentiert bisherige Chat-Auswertung, Nutzerbeobachtungen und Repository-Mapping. Kein vollständiger Original-Dart-Quellcode vorhanden; Original-App ist Flutter-AOT. APK-Symbole sind Hinweise, keine direkte Funktions-/UUID-Zuordnung. Die Rohdateien werden nicht veröffentlicht (Datenschutz/Urheberrecht).

## Quellen und Reproduzierbarkeit
- Original-App: Pauli & Co 1.1.2 (38).apks, insbesondere ARM64 libapp.so. Früherer Analysebericht nennt Dart 3.2.3; erneut prüfen, wenn relevant.
- nRF Connect: Log 2026-11-30 21_27_18.txt; Repository analyse/nrf_read_evidence.json (historische Schlüssel, insbesondere shutdown → errorState).
- Android BTSnoop: btsnoop_hci.log, 30.11.2026, 57.733 Bytes, 1.276 vollständige H4-Datensätze; Dauer ~256,837 s, 23:23:06–23:27:22 CET. Auswertung der ATT-Handles und Request/Response/Notify-Sequenzen im früheren Chat; bei neuer Analyse Originaldatei erneut bereitstellen/prüfen. Keine MAC-Adressen, keine Rohmitschnitte einchecken.
- Nutzerbeobachtungen und Hardwaretests siehe PROJECT_STATUS.md.
- Für weitergehende Prüfung: APKS entpacken, libapp.so mit SHA-256 dokumentieren, UUID-/String-Suche und AOT-Referenzen nachvollziehen; BTSnoop mit Wireshark/tshark oder Parser erneut dekodieren. Diese Übergabe ist keine neue Binäranalyse und ersetzt die Rohbelege nicht.

## GATT-Profil
Gerätename Pauli & CO pure. Fünf individuelle Services, zehn Characteristics. ASCII-Werte ohne beobachtete Nullterminierung. R=Read, W=Write mit Response, N=Notify-Eigenschaft. Handles gelten für den beobachteten Motor, nicht als universelle IDs; immer UUID-Paare verwenden.

| Service | Characteristic | Handle | Zugriff | Bedeutung |
|---|---|---|---|---|
| 5bee211b-fd32-4c89-975d-1a6c02f3437c | b2ecc691-88af-46c5-8979-c3883fc2283e | 0x002a | R,N | battery: Prozent |
| 5bee211b-fd32-4c89-975d-1a6c02f3437c | c804b020-9d55-44c7-b1ef-469bbd0042ec | 0x002d | R,N | charging: Versorgung beim Einschalten (0 Akku, 1 Netz), nicht laufender Ladezustand |
| c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284 | b206b37f-e7ab-4e5b-abd3-ad608f84b7f6 | 0x0039 | R,W,N | running: 0 inaktiv, 1 aktiv |
| c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284 | dd4254fd-cd9d-4a82-b16d-93934f35a6e3 | 0x003c | R,W,N | errorState: 0 kein Fehler gemeldet, 1 Fehler, andere unbekannt |
| 3b886a9a-e55b-4b8a-8710-5c657371412f | 04eb84ff-a86d-4695-92e5-588701d83ed5 | 0x0048 | R,W | remaining: Sekunden |
| 3b886a9a-e55b-4b8a-8710-5c657371412f | ca1b497a-fa83-4810-be34-d217001e307f | 0x004a | R,W | total: Sekunden; keine beobachteten Writes |
| d7c0dd24-ff2c-4736-a6fa-ce9687593542 | 600441c1-fd6a-40a8-ba02-8acd479d0fc1 | 0x0057 | R,W,N | swing: Stärke, Original-UI 10–20 |
| c4156a37-244b-4bd9-8720-ef152e0d2a1a | 24f76ad3-2ad6-4d70-bb93-9d7fd5f691c9 | 0x0066 | R,W | rgb: ASCII R,G,B jeweils 0–255 |
| c4156a37-244b-4bd9-8720-ef152e0d2a1a | 5244aab8-b4a5-48c6-838d-fd447247e3b8 | 0x0068 | R,W | brightness: Prozent 0–100 |
| c4156a37-244b-4bd9-8720-ef152e0d2a1a | a4feaf2d-f0ae-4598-aa82-3f7c860e38a9 | 0x006a | R,W | extra: unbekannt, bisher 75, nicht schreiben |

Standard Device Information 180A inzwischen am 07.12.2026 ausgelesen; siehe Ergänzung unten. 1–120 Minuten und 10–20 sind beobachtete UI-Grenzen, keine geprüften Hardware-Sicherheitsgrenzen.

## Original-App: beobachtete ATT-Writes
Alle zehn Kontrollwrites in der früheren Auswertung ATT Write Request 0x12 mit Response 0x13, keine Write Commands 0x52; CCCD-Writes getrennt. Zeit CET:
| Zeit | Feld | ASCII |
|---|---|---|
| 23:24:32.665 | errorState | 0 |
| 23:24:32.763 | running | 0 |
| 23:24:32.860 | swing | 16 |
| 23:24:32.954 | remaining | 300 |
| 23:24:33.051 | running | 1 |
| 23:24:44.539 | swing | 17 |
| 23:24:49.170 | running | 0 |
| 23:24:53.750 | running | 1 |
| 23:25:01.865 | remaining | 335 |
| 23:25:07.575 | running | 0 |

Start/Resume mit anschließendem remaining-Read (299 bzw. 282 s), Verlängerung nach Read 275 s um 60 s. Nach Stopp später remaining 330 s gelesen, also Stopp löscht Firmware-Restzeit nicht. Pause und Stopp auf dem Draht gleich, UI unterscheidet lokal. Stärke- und Aktivitäts-Notifications beobachtet; keine Timer-Notifications. CCCD für errorState, battery, running beobachtet, swing-Notify ohne im Mitschnitt sichtbares entsprechendes CCCD; Fallback Read. Keine direkten Writes an total oder extra. Rund 72 s nach Stopp keine GATT-Reads; kein Hinweis auf sekündliches Polling in dieser Sequenz.

## Aktuelle Implementierung
Ereignisorientiert, optional 5-s-Polling, Write Response und passende Wertmeldung (700 ms Wartezeit) oder Readback. onValueReceived kann auch Reads enthalten; Matching nicht als physische Bestätigung betrachten. Serialisierung und Verbindungsgeneration beachten. Start prüft Fehlerstatus statt ihn zu überschreiben; keine automatische Wiederholung oder Wiederanlauf. Countdown-Schätzung lokal mit Stopwatch, gezielte Synchronisierung, Pause einfrieren, Anzeige nach bestätigtem Stopp auf Sollzeit, bei Fehler/Disconnect verwerfen. Bei Ablauf Zustandsabfrage, kein automatischer Motorbefehl. LED-Schreiben explizit und bei inaktivem Motor/klarem Fehlerstatus.

## Fehlerbehandlung
Nutzer beobachtete am 30.11.2026 mit Testgewicht nach Entlastung: rote LED, Motor stoppt, Original-App meldet Fehler; running=0, errorState=1, remaining=154, total=240, swing=10. Keine vollständige Kenntnis der Schutzfunktionen. APK-Hinweis resetError (früher berichtet Offset 0x9ce69); normaler Start schreibt errorState=0, aber Quittierungsbedingungen eines tatsächlichen Schutzfehlers unbelegt. Nicht nachahmen; keine Fehlerreset-Funktion aktivieren, keine Schutzfehler absichtlich wiederholt provozieren. Weitere Fehlercodes und Firmware-Verhalten offen.

## APK-Funde (aus früheren Analyseberichten, nicht hier neu binär verifiziert)
13 UUID-Kandidaten in lib/protocol.dart: fünf Services, sieben beobachtete Characteristics und zusätzliche d9c6087f-d536-4d38-bfd7-6bba43d52161 (früher berichteter Offset 0x9574d, nicht auf beobachtetem Motor entdeckt). charging, total und extra nicht als Klartext-Kandidaten erfasst. Direkte Getter-UUID-Verknüpfungen im AOT-Code offen.
- BLE-Symbole: batteryLevelCharacteristic, runStateCharacteristic, errorStateCharacteristic, timerLevelCharacteristic, swingLevelCharacteristic, rgbColorCharacteristic, rgbBrightnessCharacteristic, rgbRainbowCharacteristic.
- Countdown: CountdownTimer, TimerState, startTime, endTime, pausedTime, timerDuration, TimerStateX.get#remainingTime, Timer.periodic, startTimer, stopTimer, pauseTimer, resumeTimer; app/features/timer/countdown_timer_provider.dart. Lokale Berechnung stark gestützt durch HCI; exakte Formel offen.
- Rainbow: Turn Rainbow Off (0x32553), Turn Rainbow On (0x4f291), set rainbow (0x5e6a0), setRainbow (0x8a625), rainbowCharacteristic is null (0x91135), tried to set rainbow (0x919f2), BluetoothServiceExtension|get#rgbRainbowCharacteristic (0x9d24e). Offsets aus früherer Analyse, vor Verwendung erneut verifizieren. Zusammenhang mit extra=75 nicht bewiesen; Geschwindigkeit/Modus/anderer Effekt nur Hypothesen. Issue #8.
- Geräteverwaltung: lastConnected, connectToLastDevice, IsarDeviceRepository, editMotor, removeDevice, ConnectedDevicesProvider; Hinweise auf Isar und SharedPreferences. Keine Aussage über genaue Wiederverbindungsbedingungen.
- UI/State: selectedColorProvider, selectedBrightnessProvider, selectedTimeProvider, selectedSwingProvider, ThemeModeHandler, LanguageSettingsTile.
- Rekonstruierte Teilpfade: motor_controlling/motor_reporsiotry.dart (Schreibweise laut früherem Bericht), bluetooth_constants.dart, ble_service_extension.dart, ble_services/{battery_service,device_state_service,rgb_service,swing_level_service,timer_level_service}.dart; timer/countdown_timer_provider.dart; color_picker/{brightness_picker_provider,color_picker_providers}.dart; init/{ble_connect,device_state_listener,connect_timer}.dart; device_list/device_repository.dart. Pfade und Symbole vor genauer AOT-Analyse verifizieren.

## Offene Fragen
Rainbow-UUID und extra=75, total-Aktualisierung bei Start/Verlängerung, genaue Fehlerquittierungsbedingungen, Notification-Verhalten bei unterschiedlichen Firmwarevarianten, Android/iOS Hintergrund- und Wiederverbindungsverhalten. Original-App setzt laut Nutzer Helligkeit beim erneuten Öffnen auf 100; nicht automatisch übernehmen. Keine unbestätigten Schreibbefehle ausprobieren.

## Ergänzung 2026-12-07 – Original-App-Logging, Debug-Route und Geräteinformationen

**Quelle:** vom Nutzer bereitgestellte Logcat-Ausgaben (ca. 20:57–20:58 und 21:35–21:36 CET), Screenshot der Original-Debug-Seite sowie nRF-Connect-Leseprotokoll (21:42–21:44 CET). Zusammenfassung ohne Geräteadresse oder Rohlogs.

### Original-App: Laufzeitbeobachtungen
- Version 1.1.2 (38), Android-Paket com.envixo.pauliundco.de, Launcher .MainActivity, Release ohne DEBUGGABLE-Flag. Im Package-Dump keine separate Debug-Activity oder registrierten Deep Links erkennbar.
- Interne Flutter-Route /Debug über ADB erreichbar; Nutzer bestätigte den Erfolg mit Screenshot. Aufruf bei ausgeschaltetem Motor: adb shell am force-stop com.envixo.pauliundco.de; anschließend adb shell am start -W -n com.envixo.pauliundco.de/.MainActivity --es route "/Debug". Original-App kann sich selbstständig erneut verbinden. Keine APK-Modifikation erforderlich.
- DebugPage enthält Device State, Turn Rainbow On/Off sowie Service-Liste. Rainbow ist damit ein Debug-UI-Feature, nicht in der regulären UI gefunden.
- Wiederholte Betätigung beider Rainbow-Schaltflächen ohne sichtbare Änderung. Log: RGBService rainbowCharacteristic is null (z.B. 21:35:47.487 und 21:35:49.894). Die UUID a4feaf2d-f0ae-4598-aa82-3f7c860e38a9 wird trotzdem bei Discovery gefunden; d9c6087f-d536-4d38-bfd7-6bba43d52161 fehlt. Zusammenhang von extra mit Original-Rainbow unwahrscheinlicher; keine direkte Getter-Zuordnung nachgewiesen. Einschränkung: auch runStateCharacteristic is null erschien beim Seitenwechsel; Verbindungskontext als alternative Erklärung nicht ausgeschlossen. Kein HCI-Schreibnachweis für den Rainbow-Test. Keine unbekannten Schreibwerte testen.
- 20:57:10.703, 20:57:20.514, 20:57:30.527, 20:57:40.516: getDeviceState etwa alle 10 s im beobachteten Normalbetrieb (plus Listener). Ergänzt/korrigiert frühere reine Ereignismodus-Hypothese. Kein Nachweis, dass alle Characteristics periodisch gelesen werden. Read und Listener können dasselbe Ereignis abbilden.
- Lokaler Timer direkt im Log bestätigt: startTimer newState mit startTime/endTime/duration/pausedTime/status. 43 min = 2580000000 Mikrosekunden; tick etwa jede Sekunde; nach Aktivitätsmeldung 1 getDuration. Pause: turnDevice(off), pausedDevice, event 0; Fortsetzen: turnDevice(on), event 1, getDuration.
- Normalstart: setInterval, TimerLevelService setToDefault, ca. 95–99 ms später setTime, turnDevice(on), Aktivitätsmeldung und getDuration. Bedeutung von setToDefault weiterhin offen; Zuordnung zu konkretem ATT-Befehl erfordert synchrones Logcat/HCI. Kein Anlass, unbekannte Reset- oder Fehlerquittierungsbefehle nachzubilden.
- Helligkeits-Setter bei Sliderbewegung etwa alle 105 ms protokolliert. Original-App versucht nach Verbindungsverlust automatisch erneut zu verbinden. Wiederverbindung nach Pause meldete Restzeit 52 s. P&C Steuerung übernimmt keinen automatischen Motorstart.

### nRF Connect: erstmals verifiziertes Geräteprofil
Standardservice 180A:
| Characteristic | Wert | ASCII-Hex |
|---|---|---|
| 2A29 Hersteller | Pauli & Co Manufaktur GmbH | 50 61 75 6C 69 20 26 20 43 6F 20 4D 61 6E 75 66 61 6B 74 75 72 20 47 6D 62 48 |
| 2A24 Modell | pure | 70 75 72 65 |
| 2A27 Hardware | 1.7 | 31 2E 37 |
| 2A26 Firmware | 2.1 | 32 2E 31 |

Zwei vollständige Reads (21:42:49–50 und 21:43:50–52), je 17 lesbare Characteristics, identische Werte:
| Feld | ASCII | Hex |
|---|---|---|
| battery | 93 | 39 33 |
| charging | 0 | 30 |
| running | 0 | 30 |
| errorState | 0 | 30 |
| remaining | 60 | 36 30 |
| total | 60 | 36 30 |
| swing | 16 | 31 36 |
| rgb | 74,25,205 | 37 34 2C 32 35 2C 32 30 35 |
| brightness | 47 | 34 37 |
| extra | 75 | 37 35 |

Alle fünf individuellen Services und zehn Characteristics erneut bestätigt. Swing weiterhin mit N-Eigenschaft ohne sichtbaren CCCD. Erster Verbindungsversuch GATT 133, zweiter erfolgreich. Connection interval 48.75 ms, latency 0, timeout 5000 ms beobachtet; keine allgemeine Vorgabe für die App.

### Helligkeit und Rainbow: Schlussfolgerungen
Original-App loggte beim Initialisieren um 21:35:41, 21:36:05 und 21:36:38 jeweils brightness: 141; nRF später 47. 141 = 3 × 47, aber Messungen nicht gleichzeitig und kein Beweis einer Umrechnung. 0–100 bleibt bisher beobachteter/implementierter Steuerbereich; keine Bereichsausweitung ohne Beleg. Weitere Analyse von getBrightness/receiveBrightness und synchroner BLE-Mitschnitt als Forschungs-TODO.
Extra=75 ist eindeutig ASCII 37 35, kein einzelnes Byte 0x4B oder 0x75. Firmwareinterne Bitmaskeninterpretation bleibt theoretisch möglich, Funktion unbekannt. Nur lesen. Rainbow für HW 1.7/FW 2.1 mit Original-App nicht erfolgreich, keine Aussage über andere Varianten.

## Randnotiz: öffentliche Referenzen zur Original-App (07.12.2026)

- Niklas Bartsch führt Pauli & Co als Kundenprojekt in seinem [Entwicklerportfolio](https://wirbauendeineapp.de/) (Flutter, BLE, Wippgeschwindigkeit, Timer, LED und Sicherheitsstopp bei Widerstandserkennung).
- Sein [Projektbericht „Smart Motion – Federwiegen intelligent steuern“ vom 27.11.2024](https://niklasbartsch.de/smart-motion-federwiegen-intelligent-steuern/) beschreibt die App für PAULI & CO pure, Android/iOS, Flutter, BLE, responsives UI und Zustandsverwaltung mit einem Werkzeug wie Riverpod. Automatische Abschaltung und visuelle Warnungen werden als Produktfunktionen beschrieben. Die Verteilung der Schutzfunktionen zwischen App und Firmware wird nicht erläutert; keine Sicherheitsfreigabe für die Ersatz-App daraus ableitbar.
- Der Bericht ist eine Projektvorstellung, keine wissenschaftliche BLE-Arbeit. Das Portfolio nennt als Bachelorarbeitsprojekt vielmehr die Migration der Owl2go-App von React zu Flutter.
- Android-Paketname com.envixo.pauliundco.de weist auf Envixo hin; dessen genaue Rolle, mögliche Vorgängerversionen und Zuständigkeit für Firmware bleiben ungeklärt.
- Keine öffentliche BLE-Spezifikation oder Originalquellcode in den untersuchten Quellen gefunden. Keine Kontaktaufnahme erfolgt. Herkunftsrecherche damit vorerst abgeschlossen; keine Änderung am Protokoll oder an der Roadmap.
