# Entwicklungsfahrplan

Unverbindliche Vorschläge, keine Release-Zusagen. Der Fahrplan beschreibt mögliche nächste Schritte für den Entwicklungsstand `0.7.0+8`.

## Kurzfristig

1. Android-Build, statische Analyse und Dart-Tests für den aktuellen Stand ausführen und Ergebnisse dokumentieren.
2. Die aktuelle Oberfläche auf unterstützten Android-Geräten prüfen; iOS-Build und -Bedienung separat verifizieren.
3. Zustandswechsel, Verbindungsverlust, fehlende BLE-Meldungen und Fehleranzeigen mit leerer Wiege und unter Aufsicht testen.
4. Rückmeldungen und bestätigte Testergebnisse im Changelog festhalten.

## Mögliche Weiterentwicklung

- **Modularisierung:** BLE-Verwaltung, Ansichten, Diagnose und Darstellung schrittweise aus `lib/main.dart` auslagern, ohne dabei unbelegte Protokolländerungen vorzunehmen.
- **Bedienungsstabilität:** Lebenszyklus, Wiederverbindung, Notifications, Zeitablauf und konkurrierende Aktionen auf Android und iOS prüfen. Eine Wiederverbindung darf niemals automatisch einen Motorstart auslösen.
- **Protokollanalyse:** offene Fragen zu Zusatzbeleuchtung, Firmwarevarianten und Fehlersemantik nur anhand reproduzierbarer Beobachtungen weiter untersuchen.
- **Release-Reife:** vor einer regulären Veröffentlichung unabhängige Sicherheitsbewertung sowie vollständige Plattform- und Regressionstests durchführen.

## Offene Analyse

- [Issue #8: unbekannte LED-Characteristic / Rainbow](https://github.com/massenmacher/pauli_co_re/issues/8)
- Offene Fragen und Einschränkungen: [docs/REVERSE_ENGINEERING.md](REVERSE_ENGINEERING.md)

Keine unbekannten Schreibwerte ausprobieren. Rohmitschnitte oder APKs mit personenbezogenen Geräteinformationen nicht veröffentlichen.
