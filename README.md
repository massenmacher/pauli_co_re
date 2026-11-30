# Pure Wiegensteuerung – v0.6.1 (experimentell)

## Neu in v0.6.1
Lokale Countdown-Schätzung mit monotoner Uhr, Rücksetzen der Anzeige nach bestätigtem Stopp, kompakte laufende Bedienung und Stärke ±1. Issues #2–#5. Hardwaretest von v0.6 durch Nutzer erfolgreich (Start, Steuerung, Pause, Zeitverlängerung); neue Änderungen noch nicht kompiliert oder am Gerät geprüft. Keine Sicherheitsfreigabe.

## Neu in v0.6
- Fehlerstatus `errorState` (historischer Schlüssel `shutdown`), UUID `dd4254fd-cd9d-4a82-b16d-93934f35a6e3`: ASCII 0 = kein Fehler gemeldet, 1 = Fehler gemeldet, andere oder fehlende Werte = unbekannt. Nutzerbeobachtung am 30.11.2026: Entlastung mit Testgewicht, rote LED, Original-App meldet einen Fehler; Motoraktivität 0, Fehlerstatus 1, Restzeit 154 s, Gesamtzeit 240 s, Stärke 10. Das ist keine vollständige Spezifikation der Schutzfunktion.
- Fehleranzeige, keine automatische Quittierung oder Wiederanlauf, LED-Schreiben bei Fehler oder unbekanntem Status gesperrt. Motor-Schreibbefehle nur nach expliziter Freigabe des Testmodus pro Verbindung. Start, Pause, Fortsetzen, Stopp, Stärke und Restzeit implementiert; kein Fehlerstatus-Schreiben. Die Zustandsprüfung allein ist keine Sicherheitsfreigabe.
- Ereignismodus standardmäßig ohne periodisches Polling; optionales 5-Sekunden-Polling im Info-Tab. Write Response plus passende Wertmeldung oder gezieltes Rücklesen. Keine automatische Wiederholung. Anzeigen im Ereignismodus sind zuletzt empfangene Werte. Netzversorgung beim Einschalten durch Nutzer verifiziert (0 Akku, 1 Netz).
- Demo mit Stärke 10–20, Laufzeit 1–120 Minuten (beobachtete UI-Grenzen, keine verifizierten Hardwaregrenzen), Pause/Fortsetzen und Stopp. Diagnoseexport Schema 4 mit begrenztem Ereignisverlauf.
- Flutter 3.50.1 / Dart 3.14.0 wurden vom Nutzer für den bisherigen Stand gemeldet. Abhängigkeiten unverändert. GitHub Actions bleibt entfernt.
- v0.5 LED-Farbe und Helligkeit mit Rücklesen wurden vom Nutzer erfolgreich am Gerät getestet; v0.6 noch nicht kompiliert oder am Gerät geprüft.

Die folgenden Angaben zu v0.5 und v0.4 sind historisch.

## Neu in v0.5
Nur LED-Test: Farbe oder Helligkeit separat explizit senden, nur bei frisch gemeldetem inaktivem Motor, mit GATT-Schreibbestätigung und Rücklesen. Keine Motorbefehle und keine automatische Übertragung. Leseformat als experimentelles Schreibformat, Hardwareprüfung ausstehend. Notify für Akku, Ladestatus, Aktivität und Systemmeldung; Polling bleibt erhalten. Keine Sicherheitsüberwachung. Nur leer und beaufsichtigt testen.

Die folgenden v0.4-Angaben sind historisch.

Unabhängiger Flutter-Quellcode-Prototyp für Android und iOS. Nur Diagnose mit leerer Wiege und unter Aufsicht. Experimentelle Motorsteuerung, keine Sicherheitsüberwachung, nicht mit einem Baby verwenden.

## Neu in v0.4
- 5 individuelle Dienste und 10 Characteristics aus den nRF-Connect-Logs, exakte Prüfung der Service/Characteristic-Paare vor dem Lesen.
- Manuell bestätigte Verbindung; sequenzielle Leseabfragen alle fünf Sekunden nach Abschluss der vorherigen Abfrage. Keine Notify-Abonnements in dieser Version und keine direkten GATT-Schreibbefehle.
- Live-Diagnose mit Akkustand, Motoraktivität, Rest-/Gesamtlaufzeit und Schwingstärke. Ring zeigt gemessene Restlaufzeit, keinen unabhängigen Live-Countdown. Pause und Stopp nicht unterscheidbar.
- Farbtab mit tatsächlichen RGB-/Helligkeitswerten separat von der lokalen HSV-Simulation. Keine Initialisierung auf 100 % am Motor.
- Ladestatus ist eine Hypothese; zwei unbekannte Parameter bleiben unverändert. Diagnosewerte werden bei Verbindungsverlust oder Lesefehler verworfen. Keine automatische Wiederverbindung oder automatischer Start.
- JSON-Export des aktuell gelesenen Profils mit Zeitstempeln. Keine MAC-Adresse im Export. Vor Weitergabe prüfen.
- Offline im eigenen App-Code; Abhängigkeiten und Plattformverhalten separat prüfen.

## Diagnose
Original-App trennen, nicht deinstallieren. Nur am leeren Gerät testen. Im Geräte-Tab eigenen Motor auswählen und bestätigen. Wiege-Tab zeigt Lesewerte, Farbe-Tab trennt Motorwerte und Demo. Bei Bedarf Diagnose-JSON im Geräte-Tab kopieren. Verbindung manuell trennen. Nicht als Anzeige für einen sicheren Motorzustand verwenden.

## Build
Die nativen Flutter-Plattformordner sind im Repository vorhanden; setup.py nicht erneut ausführen. Benötigt werden Python 3, Flutter mit Dart >=3.5 (Flutter 3.24 oder neuer; genaue SDK-Kombination noch nicht getestet), Android SDK bzw. für iOS macOS mit Xcode und gültiger Signierung. Internetzugriff zum erstmaligen Laden der Abhängigkeiten ist erforderlich. `flutter_blue_plus` verwendet ^2.3.16; pubspec.lock ist eingecheckt. Die `pubspec.lock` danach für reproduzierbare Builds aufbewahren. Lizenzbedingungen der Abhängigkeiten vor Verteilung prüfen.

Im entpackten Projektordner:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Unter Windows ggf. `py tools/setup.py`. Erst nach erfolgreicher Analyse und Tests mit leerer Wiege und beaufsichtigt ausprobieren. Android-APK: `flutter build apk --debug`; Ergebnis `build/app/outputs/flutter-apk/app-debug.apk`. Für iOS `open ios/Runner.xcworkspace`, Signing & Capabilities konfigurieren und auf das eigene iPhone installieren; ggf. CocoaPods, Developer Mode und Apple-Account erforderlich. Es liegt kein kompiliertes APK/IPA bei. Die aktuelle Umgebung verfügt nicht über Flutter, Android SDK oder Xcode; der Build ist nicht ausgeführt worden.

## Belege und Grenzen
`analyse/nrf_read_evidence.json` enthält 73 ASCII-Lese-/Notify-Beobachtungen aus dem vollständigen Log vom 30.11.2026 sowie die Zuordnung aller UUIDs. Die früheren APK- und HCI-Belege bleiben als historische Daten erhalten. Zusatzbeleuchtung ist nicht abschließend interpretiert; Fehlerstatus ist durch die oben genannte Beobachtung gestützt, weitere Fehlercodes und Quittierungssemantik bleiben offen. Ein Leseformat beweist keine Schreibsemantik oder Sicherheitsgrenze. Die normalen Motor-Schreibsequenzen sind im HCI-Mitschnitt beobachtet; Quittierung eines realen Schutzfehlers und technische Sicherheitsprüfung bleiben offen. Keine Nutzung mit Baby.

`python3 tools/check_static.py` prüft die strukturelle Übereinstimmung und die eingeschränkten LED- und Motor-Schreibpfade; dies ist keine Sicherheitsprüfung. Dart-Tests enthalten zusätzliche Parserfälle, wurden mangels SDK nicht ausgeführt. Kein APK/IPA vorhanden; keine Hardwaretests. 
