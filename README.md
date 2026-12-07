# Pure Wiegensteuerung

Unabhängiger Flutter-Quellcode-Prototyp für Android und iOS. Experimentelle Motorsteuerung ausschließlich mit leerer Wiege unter Aufsicht. Keine Sicherheitsüberwachung, nicht mit einem Baby verwenden.

Aktueller Entwicklungsstand: v0.7.0. Die Versionshistorie steht in [CHANGELOG.md](CHANGELOG.md).

## Diagnose
Original-App trennen, nicht deinstallieren. Nur am leeren Gerät testen. Unter Einstellungen das Bluetooth-Gerät auswählen und bestätigen. Wiege-Tab zeigt Motorwerte und bietet einen ausdrücklich freizugebenden Motor-Testmodus; Licht-Tab trennt Motorwerte und Demo. Bei Bedarf Diagnose-JSON unter Einstellungen → Entwicklermodus kopieren. Verbindung manuell trennen. Nicht als Anzeige für einen sicheren Motorzustand verwenden.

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
`analyse/nrf_read_evidence.json` enthält 73 ASCII-Lese-/Notify-Beobachtungen aus dem vollständigen Log vom 30.11.2026 sowie die Zuordnung aller UUIDs. Die früheren APK- und HCI-Belege bleiben als historische Daten erhalten. Zusatzbeleuchtung ist nicht abschließend interpretiert; Fehlerstatus ist durch die im Changelog dokumentierte Beobachtung gestützt, weitere Fehlercodes und Quittierungssemantik bleiben offen. Ein Leseformat beweist keine Schreibsemantik oder Sicherheitsgrenze. Die normalen Motor-Schreibsequenzen sind im HCI-Mitschnitt beobachtet; Quittierung eines realen Schutzfehlers und technische Sicherheitsprüfung bleiben offen. Keine Nutzung mit Baby.

`python3 tools/check_static.py` prüft die strukturelle Übereinstimmung und die eingeschränkten LED- und Motor-Schreibpfade; dies ist keine Sicherheitsprüfung. Dart-Tests enthalten zusätzliche Parserfälle, wurden mangels SDK nicht ausgeführt. Kein APK/IPA im Repository vorhanden. Die bisherigen Hardwaretests sind im Changelog dokumentiert; der aktuelle überarbeitete Stand ist noch nicht am Gerät geprüft. 
