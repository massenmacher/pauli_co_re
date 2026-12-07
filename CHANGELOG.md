# Changelog

Änderungen in absteigender Versionsreihenfolge. Die älteren Abschnitte beschreiben den jeweiligen historischen Stand.

## 0.7.0 (Entwicklung)

- Geräteinformationen (Hersteller, Modell, Hardware-Revision, Firmware-Version) beim Verbinden optional lesen, in Einstellungen anzeigen und in Diagnoseexport Schema 5 aufnehmen. Fehlende Angaben blockieren die Profilprüfung nicht.
- Im bestätigten Ruhezustand ausschließlich Start über volle Breite; laufend Stopp/Pause, pausiert Stopp/Fortsetzen. Bei unklarem Zustand Stopp statt Start.

- Farbe und Helligkeit über eine gemeinsame Schaltfläche übernehmen; sequenzielle BLE-Schreibvorgänge mit separater Zustandsprüfung und Rücklesen, Teilerfolg anzeigen, keine automatische Wiederholung.

- Farbvorschau zeigt die gewählte HSV-Farbe unabhängig vom separaten LED-Helligkeitsregler.

- Verbindungsdialog ohne Diagnose-Bezeichnung, vereinfachte Verbindungsfehlermeldung. Bluetooth-Geräteliste sortierbar (Pure zuerst, Name A–Z, Signalstärke); mögliche Pure-Geräte hervorgehoben. Liste bei aktiver Verbindung ausgeblendet.

- Drei Tabs: Wiege, Licht, Einstellungen. Technische Diagnose, Rohwerte, GATT-UUIDs, JSON-Export, Polling und Demo im Entwicklermodus.
- Timer-Ring und kompakte Plus-/Minus-Bedienelemente in wiederverwendbare Widgets ausgelagert. Kompakte Statuszeile mit Bluetooth-Symbol, Gerätename, grafischer Akkuanzeige und Prozentwert. Vor Start Laufzeit-Slider (1–120 min) mit ±1-Minuten-Feineinstellung und Stärke-Stepper für lokale Sollwerte. Während einer Sitzung ausschließlich Plus-/Minus-Tasten für bestätigte Gerätewerte und gezielte Änderungen; keine Slider.
- Licht-Bedienelemente ausgeblendet, wenn Änderungen nicht möglich sind. Fehlermeldungen bleiben sichtbar. Testmodus kann bei aktiver, pausierter oder unklarer Motoraktivität nicht deaktiviert werden.
- Der aktuelle Stand wurde vom Nutzer kompiliert und am Gerät getestet. Motorsteuerung und reguläre Lichtfunktionen wurden erprobt. Die Funktion des zusätzlichen Merkmals im Beleuchtungs-Cluster ist weiterhin offen; ein Zusammenhang mit „Rainbow“ wird vermutet. An den Motor-Schreibsequenzen wurden in dieser UI-Überarbeitung keine Änderungen vorgenommen.

## 0.6.1
Lokale Countdown-Schätzung mit monotoner Uhr, Rücksetzen der Anzeige nach bestätigtem Stopp, kompakte laufende Bedienung und Stärke ±1. Issues #2–#5. Hardwaretest von v0.6 durch Nutzer erfolgreich (Start, Steuerung, Pause, Zeitverlängerung); neue Änderungen noch nicht kompiliert oder am Gerät geprüft. Keine Sicherheitsfreigabe.

## 0.6
- Fehlerstatus `errorState` (historischer Schlüssel `shutdown`), UUID `dd4254fd-cd9d-4a82-b16d-93934f35a6e3`: ASCII 0 = kein Fehler gemeldet, 1 = Fehler gemeldet, andere oder fehlende Werte = unbekannt. Nutzerbeobachtung am 30.11.2026: Entlastung mit Testgewicht, rote LED, Original-App meldet einen Fehler; Motoraktivität 0, Fehlerstatus 1, Restzeit 154 s, Gesamtzeit 240 s, Stärke 10. Das ist keine vollständige Spezifikation der Schutzfunktion.
- Fehleranzeige, keine automatische Quittierung oder Wiederanlauf, LED-Schreiben bei Fehler oder unbekanntem Status gesperrt. Motor-Schreibbefehle nur nach expliziter Freigabe des Testmodus pro Verbindung. Start, Pause, Fortsetzen, Stopp, Stärke und Restzeit implementiert; kein Fehlerstatus-Schreiben. Die Zustandsprüfung allein ist keine Sicherheitsfreigabe.
- Ereignismodus standardmäßig ohne periodisches Polling; optionales 5-Sekunden-Polling im Info-Tab. Write Response plus passende Wertmeldung oder gezieltes Rücklesen. Keine automatische Wiederholung. Anzeigen im Ereignismodus sind zuletzt empfangene Werte. Netzversorgung beim Einschalten durch Nutzer verifiziert (0 Akku, 1 Netz).
- Demo mit Stärke 10–20, Laufzeit 1–120 Minuten (beobachtete UI-Grenzen, keine verifizierten Hardwaregrenzen), Pause/Fortsetzen und Stopp. Diagnoseexport Schema 4 mit begrenztem Ereignisverlauf.
- Flutter 3.50.1 / Dart 3.14.0 wurden vom Nutzer für den bisherigen Stand gemeldet. Abhängigkeiten unverändert. GitHub Actions bleibt entfernt.
- v0.5 LED-Farbe und Helligkeit mit Rücklesen wurden vom Nutzer erfolgreich am Gerät getestet; v0.6 anschließend durch den Nutzer erfolgreich am Gerät getestet (Start, Steuerung, Pause und Timerverlängerung).

## 0.5
Nur LED-Test: Farbe oder Helligkeit separat explizit senden, nur bei frisch gemeldetem inaktivem Motor, mit GATT-Schreibbestätigung und Rücklesen. Keine Motorbefehle und keine automatische Übertragung. Leseformat als experimentelles Schreibformat, Farbe und Helligkeit anschließend erfolgreich am Gerät getestet. Notify für Akku, Ladestatus, Aktivität und Systemmeldung; Polling bleibt erhalten. Keine Sicherheitsüberwachung. Nur leer und beaufsichtigt testen.

## 0.4
- 5 individuelle Dienste und 10 Characteristics aus den nRF-Connect-Logs, exakte Prüfung der Service/Characteristic-Paare vor dem Lesen.
- Manuell bestätigte Verbindung; sequenzielle Leseabfragen alle fünf Sekunden nach Abschluss der vorherigen Abfrage. Keine Notify-Abonnements in dieser Version und keine direkten GATT-Schreibbefehle.
- Live-Diagnose mit Akkustand, Motoraktivität, Rest-/Gesamtlaufzeit und Schwingstärke. Ring zeigt gemessene Restlaufzeit, keinen unabhängigen Live-Countdown. Pause und Stopp nicht unterscheidbar.
- Farbtab mit tatsächlichen RGB-/Helligkeitswerten separat von der lokalen HSV-Simulation. Keine Initialisierung auf 100 % am Motor.
- Ladestatus ist eine Hypothese; zwei unbekannte Parameter bleiben unverändert. Diagnosewerte werden bei Verbindungsverlust oder Lesefehler verworfen. Keine automatische Wiederverbindung oder automatischer Start.
- JSON-Export des aktuell gelesenen Profils mit Zeitstempeln. Keine MAC-Adresse im Export. Vor Weitergabe prüfen.
- Offline im eigenen App-Code; Abhängigkeiten und Plattformverhalten separat prüfen.

