# Entwicklungsfahrplan

Stand 2026-12-07; Vorschlag, keine zugesagten Releases. Vor Implementierung PROJECT_STATUS.md und REVERSE_ENGINEERING.md lesen.

| Version | Schwerpunkt | Akzeptanzkriterien |
|---|---|---|
| 0.7.0 | UI fertigstellen | Kompakte Statusleiste, initialer Laufzeit-Slider, während Lauf/Pause nur ±1, keine doppelte Bedienung, drei Tabs, Diagnose optional, verständliche Bluetooth-Liste, App-Name P&C Steuerung. Fehlerwarnungen erhalten. Nutzerfeedback und Regressionstests. |
| 0.7.1 | Modularisierung | main.dart verkleinern; BLE-Controller, Screens, Diagnostik, Theme und Widgets trennen; keine Protokolländerung; Parser/Countdown/Befehlssequenzen testbar. |
| 0.8.0 | Gespeicherte Einstellungen | Zuletzt verwendetes Gerät, manuell gespeicherte Geräte, Anzeigename bearbeiten/entfernen, Sollzeit, Stärke, Lichtpräferenzen lokal speichern. SharedPreferences als möglicher schlanker Ansatz, noch nicht beschlossen. Keine automatisch gesendeten Motorbefehle aus gespeicherten Werten. |
| 0.8.1 | Verbindungskomfort | Zuletzt verwendetes Gerät anbieten, explizite Verbindung, verständliche Fehler, ggf. Wiederverbindung nach Prüfung; niemals automatischer Motorstart. Mehrgeräteverwaltung zunächst als gespeicherte Liste, parallele Motorsteuerung nicht belegt. |
| 0.9.0 | Stabilisierung | Android/iOS, App-Lifecycle, Verbindungsverlust, Notification-Ausfall, Readback, Ablauf, Race Conditions, Fehlerzustände und Bedienung prüfen. Dark Mode und Sprache nach Bedarf. |
| 0.9.1 | Weitere RE-Erkenntnisse | Issue #8, Firmwarevarianten, Device Information und total/Fehlersemantik weiter klären. Nur belegte Funktionen integrieren. |
| 1.0.0 | Regulärer Release | Erst nach unabhängiger technischer Sicherheitsprüfung und Plattform-/Regressionstests. |

## Kurzfristig
1. Aktuellen Branch und offene Issues/PRs prüfen.
2. v0.7 UI am leeren Gerät testen: Start/Stop/Pause/Resume, Timer ±1 und Stärke ±1, Slider nur vor Start, Fehleranzeige, Verbindungsverlust, RGB/Helligkeit, Liste und Entwicklermodus. iOS-Name prüfen.
3. Analyse/Testbefehle aus PROJECT_STATUS.md ausführen, Ergebnisse dokumentieren.
4. v0.7 PR eröffnen/prüfen, erst nach Nutzerfreigabe mergen.
5. Modularisierung getrennt durchführen; keine unnötigen Dependency-Updates oder CI.

## Forschungs-TODO
- #8 unbekannte LED-Characteristic / Rainbow: https://github.com/massenmacher/pauli_co_re/issues/8
- APK-AOT-Referenzen für UUID-Getter und Reset-Bedingungen nachvollziehen.
- Keine Roh-APK oder Mitschnitte mit personenbezogenen Geräteinformationen veröffentlichen.
