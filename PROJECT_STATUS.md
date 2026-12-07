# P&C Steuerung – Projektübergabe

Stand: 2026-12-07. Diese Datei ist der Einstiegspunkt für neue Entwicklungssitzungen ohne vorherigen Chat-Kontext.

## Ziel
Unabhängige lokale Flutter-App für Android und iOS als Ersatz der Original-App für den Pauli & CO pure Federwiegenmotor. Hersteller-App 1.1.2 (38) ist beim Nutzer noch vorhanden. Keine Serverpflicht. Kein Herstellerprodukt; experimentell, keine technische Sicherheitsfreigabe. Ausschließlich beaufsichtigte Tests ohne Baby, physischer Ausschalter erreichbar.

## Wo weiterarbeiten?
- main: v0.6.1+7, am 07.12.2026 per GitHub-Dateiabfrage verifiziert.
- fix/v0.6.1-controls: v0.6.1+7, Bugfixes #2–#5. PR #7 historisch; bei der letzten Suche kein offener PR, Issues #2–#5 nicht mehr offen.
- feature/v0.7-ui: v0.7.0+8, aktiver UI-Entwicklungsstand. Vor neuen Änderungen Branch und PR-Status erneut prüfen. Keine automatische Zusammenführung.
- Offenes Issue #8: unbekannte LED-Characteristic/Rainbow. https://github.com/massenmacher/pauli_co_re/issues/8
- Versionshistorie: CHANGELOG.md.
- Protokoll und Belege: docs/REVERSE_ENGINEERING.md.
- Nächste Schritte: docs/ROADMAP.md.

## Implementiert / Nutzerfeedback
- v0.4: BLE-Profilprüfung und Lesewerte am Android-Gerät getestet.
- v0.5: RGB und Helligkeit einschließlich Rücklesen vom Nutzer erfolgreich getestet.
- v0.6: Motorstart, Steuerung, Pause und Timerverlängerung vom Nutzer erfolgreich getestet. Keine allgemeine Sicherheitsvalidierung.
- v0.6.1: lokaler Countdown mit monotoner Uhr, Stopp-Anzeige zurücksetzen, kompakte Bedienung, Stärke ±1; Status der einzelnen Hardwaretests nicht abschließend dokumentiert.
- v0.7: drei Tabs Wiege/Licht/Einstellungen, Entwicklermodus für Diagnose, Demo, Rohwerte, UUIDs, JSON-Export und Polling; Standard ohne Polling. Dunkelblauer Grundfarbton, rosa Ring, HSV-Farbring mit Sättigungs-/Wertfläche, Helligkeit separat.
- Nutzer hat mehrere v0.7-Zwischenstände kompiliert und ausprobiert. Feedback: keine Slider oder doppelte Einstellgruppen während Motor läuft; initiale Zeitwahl per Slider statt nur ±1; Akku/Geräteanzeige wie Mockup. Letzter Code enthält InitialDurationSlider (1–120 min, ±1) ausschließlich vor Start, DeviceStatusBar, Stärke ±1, kompakte Sitzungsbedienung. Bluetooth-Liste sortierbar: Pure zuerst (Standard), Name, Signal; normale Verbindung statt Diagnoseverbindung. App-Anzeigename P&C Steuerung in Flutter und Android verifiziert; iOS und README bei nächster Gelegenheit prüfen. Letzte Detailänderungen nicht einzeln als hardwaregetestet bestätigt.

## Code und Arbeitsweise
lib/main.dart enthält weiterhin wesentliche BLE- und UI-Logik. lib/protocol.dart enthält UUIDs/ASCII-Parser; lib/motor_state.dart Zustandsmodell; lib/motor_commands.dart Befehlsabläufe; lib/countdown.dart lokale Schätzung; lib/widgets/cradle_controls.dart TimerRing, ValueStepper, DeviceStatusBar, InitialDurationSlider. lib/color_picker.dart HSV.
Keine automatischen Wiederanläufe, kein Fehlerflag-Schreiben, keine unbekannten Schreibwerte. GATT-Schreibbestätigung ist kein Beweis mechanischer Funktion. Fehler und Verbindungsverlust müssen sichtbar bleiben. Diagnose nicht löschen, aus normaler UI auslagern. Änderungen klein und nachvollziehbar, CHANGELOG.md pflegen; keine GitHub Actions ohne ausdrücklichen Wunsch. Paketname/Bundle-ID nicht für kosmetische Umbenennung ändern.

## Build und Test
Nutzer meldete Flutter 3.50.1 / Dart 3.14.0, Android compile/targetSdk 37, flutter_blue_plus ^2.3.16, pubspec.lock eingecheckt. Keine erzwungenen Dependency-Overrides; native Plattformordner vorhanden. setup.py nicht erneut ausführen.
```sh
git fetch origin
git switch feature/v0.7-ui
git pull
flutter pub get
python3 tools/check_static.py
flutter analyze
flutter test
flutter run
```
Flutter/Hardwaretests für neue Änderungen nicht behaupten, sofern nicht tatsächlich ausgeführt. iOS-Test steht aus. Vor Merge auf leere Wiege unter Aufsicht testen.
