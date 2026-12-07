# P&C Steuerung

Flutter-App zur lokalen Diagnose und Bedienung eines Pauli-&-CO-pure-Federwiegenmotors über Bluetooth Low Energy (BLE). Das Projekt ist ein unabhängiges Forschungs- und Entwicklungsprojekt für Android und iOS.

> **Sicherheit:** Die App ist nicht vom Hersteller freigegeben und wurde nicht als Produktsicherheitslösung geprüft. Nur an einer leeren Wiege, unter Aufsicht und mit erreichbarem physischem Ausschalter testen. **Nicht mit einem Baby verwenden.**
>
> Die Nutzung erfolgt auf eigene Gefahr. Eine Haftung für Schäden durch Nutzung, Fehlbedienung oder Funktionsstörungen ist ausgeschlossen, soweit dies nach deutschem Recht zulässig ist. Unberührt bleiben insbesondere zwingende gesetzliche Haftungsfälle, etwa bei Vorsatz, grober Fahrlässigkeit, Schäden an Leben, Körper oder Gesundheit sowie nach dem Produkthaftungsgesetz.

## Entwicklungsstand

Der aktuelle Quellstand `0.7.0+8` wurde am Gerät getestet. Die App steuert den Motor; erprobt wurden unter anderem Start, Stärkeänderung, Pause/Fortsetzen und Timerverlängerung. Auch die regulären Lichtfunktionen wurden getestet. Offen ist noch die Bedeutung eines Merkmals im Beleuchtungs-Cluster, bei dem ein Zusammenhang mit der „Rainbow“-Funktion vermutet wird. Details und Testhistorie stehen im [Changelog](CHANGELOG.md) und in der [Protokolldokumentation](docs/REVERSE_ENGINEERING.md).

Änderungen und bekannte Einschränkungen stehen im [Changelog](CHANGELOG.md). Technische Beobachtungen und deren Beleglage sind in der [Protokolldokumentation](docs/REVERSE_ENGINEERING.md) festgehalten. Der [Projektstatus](PROJECT_STATUS.md) und die [Roadmap](docs/ROADMAP.md) richten sich an Mitwirkende.

Weitere Hinweise zur Datenverarbeitung und zum rechtlichen Rahmen stehen in [Daten und Recht](docs/DATENSCHUTZ_UND_RECHT.md).

## Voraussetzungen

- Flutter mit Dart SDK `>=3.5.0 <4.0.0`
- Android SDK für Android-Builds
- macOS, Xcode und gültige Signierung für iOS-Builds
- Internetzugriff zum Laden der Abhängigkeiten

Die Flutter-Plattformverzeichnisse sind im Repository enthalten. Abhängigkeiten sind in `pubspec.yaml` und `pubspec.lock` festgehalten.

## Entwickeln und prüfen

Im Projektverzeichnis:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter analyze` und `flutter test` prüfen den Quellcode. Hardwaretests bitte nur dann als durchgeführt dokumentieren, wenn sie tatsächlich stattgefunden haben.

Android-Debug-APK:

```sh
flutter build apk --debug
```

Für iOS das Workspace `ios/Runner.xcworkspace` in Xcode öffnen und Signing & Capabilities für das Zielgerät konfigurieren. Ein fertiges APK oder IPA ist nicht Bestandteil des Repositories.

## Repository-Überblick

| Pfad | Inhalt |
|---|---|
| `lib/` | Flutter-App, BLE-Kommunikation und UI |
| `test/` | Dart-Tests |
| `docs/REVERSE_ENGINEERING.md` | Beobachtetes BLE-Profil, Belege und offene Fragen |
| `PROJECT_STATUS.md` | Implementierungsstand und Hinweise für Mitwirkende |
| `docs/ROADMAP.md` | Vorschläge für nächste Arbeitsschritte |
| `CHANGELOG.md` | Änderungen nach Entwicklungsstand |
| `analyse/` | Strukturierte Analysebelege und abgeleitete Daten |
