# P&C Steuerung

Inoffizielle Flutter-App zur lokalen Diagnose und Bedienung eines Pauli-&-CO-pure-Federwiegenmotors über Bluetooth Low Energy (BLE). Das unabhängige Forschungs- und Entwicklungsprojekt ist für Android und iOS vorgesehen.

## Sicherheit und Haftung

Die App ist nicht vom Motorhersteller freigegeben. Sie ist ein experimentelles Projekt und keine geprüfte Sicherheits- oder Überwachungslösung. **Nicht mit einem Baby verwenden.** Tests ausschließlich an einer leeren Wiege, unter Aufsicht und mit erreichbarem physischem Ausschalter durchführen. Befehle und die Reaktion des Motors während des Tests direkt am Gerät beobachten.

> Die Nutzung erfolgt auf eigene Gefahr. Der Quellcode wird „wie besehen“ bereitgestellt; es wird keine Gewähr für Fehlerfreiheit oder Eignung für einen bestimmten Zweck übernommen. Eine Haftung für Schäden aus Nutzung, Fehlbedienung oder Funktionsstörungen ist – soweit gesetzlich zulässig – ausgeschlossen. Zwingende gesetzliche Haftung, insbesondere bei Vorsatz, grober Fahrlässigkeit, Schäden an Leben, Körper oder Gesundheit sowie nach dem Produkthaftungsgesetz, bleibt unberührt.

## Markenhinweis

„Pauli & CO“ und „pure“ werden ausschließlich zur Beschreibung des getesteten Geräts und der Kompatibilität verwendet. Dieses Projekt ist unabhängig und steht in keiner Verbindung zum Hersteller; es wird von diesem weder unterstützt noch autorisiert. Marken- und Produktrechte verbleiben bei den jeweiligen Rechteinhabern.

## Entwicklungsstand

Der aktuelle Quellstand `0.7.0+8` wurde am Gerät getestet. Die App steuert den Motor; erprobt wurden unter anderem Start, Stärkeänderung, Pause/Fortsetzen und Timerverlängerung. Auch die regulären Lichtfunktionen wurden getestet. Offen ist noch die Bedeutung eines Merkmals im Beleuchtungs-Cluster, bei dem ein Zusammenhang mit der „Rainbow“-Funktion vermutet wird. Details und Testhistorie stehen im [Changelog](CHANGELOG.md) und in der [Protokolldokumentation](docs/REVERSE_ENGINEERING.md).

Änderungen und bekannte Einschränkungen stehen im [Changelog](CHANGELOG.md). Technische Beobachtungen und deren Beleglage sind in der [Protokolldokumentation](docs/REVERSE_ENGINEERING.md) festgehalten. Der [Projektstatus](PROJECT_STATUS.md) und die [Roadmap](docs/ROADMAP.md) richten sich an Mitwirkende.

Weitere Hinweise zur Datenverarbeitung und zum rechtlichen Rahmen stehen in [Daten und Recht](docs/DATENSCHUTZ_UND_RECHT.md).

## Kompatibilität

Am Gerät getestet wurde der Federwiegenmotor **Pauli & CO pure**, Hardware-Revision **1.7**, Firmware **2.1**. Die App unterstützt die dabei getestete Motorsteuerung und die regulären Lichtfunktionen. Andere Hardware- oder Firmwareversionen sowie andere Modelle sind nicht verifiziert; ihre Kompatibilität kann daher nicht zugesichert werden.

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
