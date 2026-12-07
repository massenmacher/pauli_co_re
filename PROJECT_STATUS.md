# Projektstatus

Stand: 7. Dezember 2026. Diese Datei fasst den im Repository enthaltenen Entwicklungsstand zusammen und dient als Einstieg für Mitwirkende.

## Ziel und Grenzen

P&C Steuerung ist ein unabhängiger Flutter-Prototyp für die lokale Diagnose und Bedienung eines Pauli-&-CO-pure-Federwiegenmotors. Es besteht keine Serverpflicht. Die App ist kein Herstellerprodukt und wurde keiner unabhängigen technischen Sicherheitsprüfung unterzogen.

**Tests ausschließlich an einer leeren Wiege, unter Aufsicht und mit erreichbarem physischen Ausschalter durchführen. Nicht mit einem Baby verwenden.**

Der aktuelle Stand wurde am Gerät getestet. Erprobt wurden unter anderem Motorstart, Stärkeänderung, Pause/Fortsetzen und Timerverlängerung sowie die regulären Lichtfunktionen. Offen ist die Bedeutung eines Merkmals im Beleuchtungs-Cluster; ein Zusammenhang mit der „Rainbow“-Funktion wird vermutet. Details und Grenzen der Beobachtungen stehen im [Changelog](CHANGELOG.md) und in [docs/REVERSE_ENGINEERING.md](docs/REVERSE_ENGINEERING.md).

**Nutzung auf eigene Gefahr.** Für Schäden durch Nutzung, Fehlbedienung oder Fehlfunktionen wird – soweit gesetzlich zulässig – keine Haftung übernommen. Unberührt bleiben insbesondere zwingende gesetzliche Haftung, etwa für Vorsatz, grobe Fahrlässigkeit, Schäden an Leben, Körper oder Gesundheit sowie nach dem Produkthaftungsgesetz. Die Wirksamkeit eines Haftungshinweises hängt vom konkreten Einsatz- und Rechtsverhältnis ab.

## Stand im Repository

- `main` enthält den zusammengeführten UI-Entwicklungsstand `0.7.0+8`.
- Die App bietet Bereiche für Wiege, Licht und Einstellungen; technische Diagnosefunktionen sind im Entwicklermodus verfügbar.
- BLE-Protokoll, Parser, Motorzustand, Befehlsabläufe und Countdown sind teilweise in eigene Dateien ausgelagert. Ein großer Teil der BLE- und UI-Logik liegt weiterhin in `lib/main.dart`.
- Hardwaretests des aktuellen und früherer Entwicklungsstände sind im [Changelog](CHANGELOG.md) dokumentiert.
- Offene Protokollfragen und die zugehörigen Belege stehen in [docs/REVERSE_ENGINEERING.md](docs/REVERSE_ENGINEERING.md); nächste Vorschläge in [docs/ROADMAP.md](docs/ROADMAP.md).
- Datenflüsse, Datenminimierung und rechtliche Grenzen: [docs/DATENSCHUTZ_UND_RECHT.md](docs/DATENSCHUTZ_UND_RECHT.md).

## Wichtige technische Grenzen

- Keine automatische Wiederaufnahme oder automatische Motorsteuerung beim Verbinden.
- Kein Schreiben des Fehlerstatus und keine unbekannten Schreibwerte.
- Unbekannte oder nicht bestätigte Gerätezustände dürfen nicht als sicherer Zustand interpretiert werden.
- Eine GATT-Schreibbestätigung beweist weder mechanische Ausführung noch Sicherheit.
- Diagnoseausgaben können Geräteinformationen enthalten. Vor einer Weitergabe prüfen.

## Entwicklung

```sh
flutter pub get
flutter analyze
flutter test
```

Nur tatsächlich ausgeführte Prüfungen als erfolgreich dokumentieren. `flutter analyze` und `flutter test` sind keine Sicherheitsprüfungen. Für Hardwaretests gelten die oben genannten Einschränkungen.

Versionsänderungen bitte in `CHANGELOG.md` festhalten. Protokolländerungen benötigen nachvollziehbare Belege in der Reverse-Engineering-Dokumentation. Keine CI- oder Abhängigkeitsänderungen ohne konkreten Bedarf.
