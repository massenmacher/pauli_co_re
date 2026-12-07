# Technischer Forschungsbericht: BLE-Schnittstelle des Pauli & CO pure

**Stand:** 7. Dezember 2026

**Untersuchungsgegenstand:** BLE-Kommunikation zwischen der Android-App Pauli & Co 1.1.2 (38) und einem Federwiegenmotor, Hardware-Revision 1.7, Firmware 2.1.

## 1. Ziel und Umfang

Dieser Bericht dokumentiert die bisher beobachtete BLE-Schnittstelle, ausgewählte Kommunikation zwischen Original-App und Motor sowie daraus abgeleitete Erkenntnisse für das unabhängige Projekt P&C Steuerung. Beobachtungen, Schlussfolgerungen und offene Hypothesen werden getrennt dargestellt.

Die Motorsteuerung und die regulären Lichtfunktionen von P&C Steuerung wurden am Gerät getestet. Die Funktion eines zusätzlichen Merkmals im Beleuchtungs-Cluster ist noch ungeklärt; ein Zusammenhang mit einer „Rainbow“-Funktion wird vermutet, ist jedoch nicht nachgewiesen.

Die Original-App ist eine Flutter-AOT-Anwendung. Vollständiger Quellcode liegt nicht vor. APK-Symbole und gefundene Zeichenfolgen liefern Hinweise, belegen aber für sich allein keine UUID-Zuordnung oder Laufzeitfunktion.

## 2. Quellen und Methode

- **BLE-Leseprotokoll:** `analyse/nrf_read_evidence.json`, nRF Connect, 30. November 2026. Enthält 73 Lese- und Notify-Beobachtungen sowie die Zuordnung von fünf herstellerspezifischen Diensten und zehn Merkmalen.
- **Android-Bluetooth-Mitschnitt:** BTSnoop/HCI vom 30. November 2026. Die ausgewertete Datei umfasste 57.733 Bytes und 1.276 vollständige H4-Datensätze über rund 256,8 Sekunden (23:23:06–23:27:22 CET). Rohmitschnitte sind nicht im Repository enthalten.
- **Original-App-Beobachtungen:** Laufzeitprotokolle, Debug-Ansicht und Bedienversuche vom 7. Dezember 2026.
- **Geräteinformationen:** Standard-Bluetooth-Service Device Information (UUID `180A`) sowie zwei vollständige nRF-Connect-Lesevorgänge am 7. Dezember 2026.
- **Quellcodeabgleich:** `lib/protocol.dart` und die aktuelle Implementierung in `lib/`.

Die Daten belegen das beobachtete Gerät und die konkreten Mitschnitte, nicht sämtliche Hardware- oder Firmwarevarianten. Handles sind daher nur Kontext; Implementierungen sollten UUID-Paare verwenden. Rohdaten, Gerätekennungen und APK-Dateien werden aus Datenschutz- und Rechteabwägungen nicht mitgeführt.

## 3. Zusammenfassung der Ergebnisse

1. Das untersuchte Gerät stellt fünf herstellerspezifische BLE-Dienste mit zehn Merkmalen bereit. Die Werte der untersuchten Merkmale werden als ASCII übertragen.
2. Der aktuelle Stand von P&C Steuerung wurde am Gerät getestet. Motorstart, Stärkeänderung, Pause/Fortsetzen und Timerverlängerung sowie die regulären Lichtfunktionen wurden erprobt.
3. Im beobachteten Original-App-Mitschnitt erfolgten Steuerungswrites als ATT Write Request mit Antwort. Eine Pause und ein Stopp waren auf BLE-Ebene nicht unterscheidbar; die Original-App unterscheidet sie offenbar zusätzlich lokal.
4. Die Funktion des Merkmals `extra` im Beleuchtungs-Cluster ist unbekannt. Die Original-App enthält Hinweise auf eine Rainbow-Funktion; ein Bezug zu `extra` ist eine Arbeitshypothese.
5. Beobachtete Bediengrenzen und erfolgreich ausgeführte Einzeltests sind keine allgemeine Spezifikation des Motors und keine Aussage über alle Firmwarestände.

## 4. Beobachtetes GATT-Profil

Zugriffsspalte: **R** = lesbar, **W** = beschreibbar, **N** = Notify-Eigenschaft. Werte ohne beobachtete Nullterminierung.

| Dienst-UUID | Merkmal-UUID | Handle* | Zugriff | Beobachtete Bedeutung |
|---|---|---:|:---:|---|
| `5bee211b-fd32-4c89-975d-1a6c02f3437c` | `b2ecc691-88af-46c5-8979-c3883fc2283e` | `0x002a` | R, N | `battery`: Akkustand in Prozent |
| `5bee211b-fd32-4c89-975d-1a6c02f3437c` | `c804b020-9d55-44c7-b1ef-469bbd0042ec` | `0x002d` | R, N | `charging`: beim Einschalten erkannte Versorgung, 0 = Akku, 1 = Netz; kein laufender Ladezustand |
| `c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284` | `b206b37f-e7ab-4e5b-abd3-ad608f84b7f6` | `0x0039` | R, W, N | `running`: 0 = inaktiv, 1 = aktiv |
| `c1a8fbf1-bbcb-4de8-ac90-a2584b0ef284` | `dd4254fd-cd9d-4a82-b16d-93934f35a6e3` | `0x003c` | R, W, N | `errorState`: 0 = kein Fehler gemeldet, 1 = Fehler gemeldet, andere Werte = unbekannt |
| `3b886a9a-e55b-4b8a-8710-5c657371412f` | `04eb84ff-a86d-4695-92e5-588701d83ed5` | `0x0048` | R, W | `remaining`: Restzeit in Sekunden |
| `3b886a9a-e55b-4b8a-8710-5c657371412f` | `ca1b497a-fa83-4810-be34-d217001e307f` | `0x004a` | R, W | `total`: Gesamtzeit in Sekunden; in den Mitschnitten kein Write beobachtet |
| `d7c0dd24-ff2c-4736-a6fa-ce9687593542` | `600441c1-fd6a-40a8-ba02-8acd479d0fc1` | `0x0057` | R, W, N | `swing`: Stärke; Original-App zeigt 10–20 |
| `c4156a37-244b-4bd9-8720-ef152e0d2a1a` | `24f76ad3-2ad6-4d70-bb93-9d7fd5f691c9` | `0x0066` | R, W | `rgb`: drei kommaseparierte RGB-Dezimalwerte |
| `c4156a37-244b-4bd9-8720-ef152e0d2a1a` | `5244aab8-b4a5-48c6-838d-fd447247e3b8` | `0x0068` | R, W | `brightness`: Helligkeit; beobachteter Steuerbereich 0–100 |
| `c4156a37-244b-4bd9-8720-ef152e0d2a1a` | `a4feaf2d-f0ae-4598-aa82-3f7c860e38a9` | `0x006a` | R, W | `extra`: gelesener Wert 75 (ASCII `37 35`); Bedeutung unbekannt |

\* Handles gelten nur für das untersuchte Gerät und können variieren. Die aufgeführten Werte und UI-Bereiche sind Beobachtungen, keine garantierten Hardwaregrenzen.

## 5. Beobachtete Steuerungssequenz

Im ausgewerteten Mitschnitt waren alle zehn aufgeführten Kontrollwrites ATT Write Requests (`0x12`) mit Antwort (`0x13`); Write Commands (`0x52`) wurden dabei nicht beobachtet. CCCD-Schreibvorgänge sind davon getrennt.

| Zeit (CET) | Merkmal | Wert (ASCII) |
|---|---|---:|
| 23:24:32.665 | `errorState` | `0` |
| 23:24:32.763 | `running` | `0` |
| 23:24:32.860 | `swing` | `16` |
| 23:24:32.954 | `remaining` | `300` |
| 23:24:33.051 | `running` | `1` |
| 23:24:44.539 | `swing` | `17` |
| 23:24:49.170 | `running` | `0` |
| 23:24:53.750 | `running` | `1` |
| 23:25:01.865 | `remaining` | `335` |
| 23:25:07.575 | `running` | `0` |

Im selben Ablauf folgten auf Start/Fortsetzen Reads von `remaining` (299 bzw. 282 Sekunden). Eine Verlängerung erhöhte einen gelesenen Wert von 275 auf 335 Sekunden. Nach Stopp wurde später `remaining=330` gelesen; der Stopp setzt die Firmware-Restzeit demnach in diesem Ablauf nicht zurück. Pause und Stopp waren im Mitschnitt beide `running=0`; eine Unterscheidung auf Protokollebene wurde nicht beobachtet.

Notifications für Stärke und Aktivität wurden beobachtet. Für `errorState`, `battery` und `running` waren CCCD-Schreibvorgänge sichtbar. Für `swing` wurde eine Notify-Eigenschaft, aber kein zugehöriger CCCD-Write im Mitschnitt gesehen; die App verwendet deshalb auch einen Read-Fallback. Timer-Notifications und Writes an `total` oder `extra` wurden nicht beobachtet. Rund 72 Sekunden nach dem Stopp waren in diesem Ausschnitt keine GATT-Reads sichtbar.

## 6. Fehlerstatus

Bei einem beobachteten Versuch mit Testgewicht wurde nach Entlastung eine rote LED und ein Motorstopp festgestellt; die Original-App zeigte einen Fehler an. Die gelesenen Werte waren `running=0`, `errorState=1`, `remaining=154`, `total=240` und `swing=10`.

Das ist eine einzelne Beobachtung und keine vollständige Spezifikation der Schutzfunktion oder ihrer Fehlercodes. In der Original-App wurden Hinweise auf eine Funktion namens `resetError` gefunden; ihre Bedingungen und Wirkung sind nicht verifiziert. P&C Steuerung schreibt den Fehlerstatus nicht zurück und implementiert keine Fehlerquittierung.

## 7. Geräteinformationen und Beleuchtungs-Cluster

Am 7. Dezember 2026 wurden über den Standardservice Device Information (`180A`) folgende Angaben ausgelesen:

| Merkmal | Wert |
|---|---|
| Hersteller (`2A29`) | Pauli & Co Manufaktur GmbH |
| Modell (`2A24`) | pure |
| Hardware-Revision (`2A27`) | 1.7 |
| Firmware-Revision (`2A26`) | 2.1 |

Zwei vollständige Reads des Geräteprofils ergaben dieselben Werte. Beispielwerte: `battery=93`, `charging=0`, `running=0`, `errorState=0`, `remaining=60`, `total=60`, `swing=16`, `rgb=74,25,205`, `brightness=47`, `extra=75`.

Die Original-App enthält Zeichenfolgen zu „Turn Rainbow On/Off“ und `rgbRainbowCharacteristic`. In der Debug-Ansicht blieb die Rainbow-Characteristic laut Log jedoch `null`; bei der UUID von `extra` wurde ein Wert gefunden. Das legt einen möglichen Zusammenhang nahe, beweist ihn aber nicht. Im Rainbow-Bedienversuch liegt kein HCI-Nachweis eines entsprechenden Writes vor. Die Funktion von `extra` bleibt deshalb offen; unbekannte Werte sollen nicht geschrieben werden.

## 8. Hinweise aus der Original-App

Die folgenden Ergebnisse stammen aus Zeichenfolgen und ausgewählten Laufzeitbeobachtungen der Original-App. Sie sind keine vollständige Rekonstruktion des Programms:

- Die Original-App enthält Symbole für Batterie, Motorzustand, Fehlerstatus, Timer, Stärke, RGB, Helligkeit und Rainbow.
- Ein lokaler Countdown ist durch Laufzeitprotokolle gestützt: Start-/Endzeit und pausierte Zeit werden lokal verwaltet; Timer-Ticks erfolgen ungefähr sekündlich.
- Während eines beobachteten Normalbetriebs wurde `getDeviceState` ungefähr alle zehn Sekunden protokolliert. Daraus folgt nicht, dass alle GATT-Merkmale periodisch gelesen werden.
- Beim Normalstart wurden `setInterval`, `setTime` und anschließend `turnDevice(on)` protokolliert. Die Zuordnung des internen Aufrufs `setToDefault` zu einem konkreten BLE-Befehl ist nicht geklärt.
- Die Original-App versucht laut Laufzeitlog nach Verbindungsverlust eine Wiederverbindung. P&C Steuerung startet den Motor nach einer Verbindung nicht automatisch.
- In der Debug-Ansicht war eine interne Flutter-Route `/Debug` erreichbar. Der Bereich zeigte Gerätezustand, Rainbow-Schaltflächen und Dienste. Dies wurde ohne Modifikation der APK beobachtet.

Bei einem Vergleich wurde in Original-App-Logs `brightness=141` und in späteren nRF-Connect-Reads `brightness=47` beobachtet. Da die Messungen nicht zeitgleich waren, belegt das Verhältnis 3:1 keine Umrechnung. Der in P&C Steuerung verwendete Bereich 0–100 bleibt daher unverändert.

## 9. Umsetzung in P&C Steuerung

Die aktuelle App prüft UUID-Paare vor dem Zugriff und verwendet den zuletzt gelesenen oder per Notification empfangenen Zustand. Motorbefehle setzen eine ausdrückliche Aktivierung des Testmodus voraus. Fehlerstatus wird nicht geschrieben; es gibt keine automatische Wiederholung oder Wiederaufnahme. Der Countdown wird lokal geschätzt und bei unklarem Zustand oder Verbindungsverlust verworfen. Lichtwerte können nur bei bekanntem, inaktivem Motorzustand und ohne gemeldeten Fehler geschrieben werden.

Diese Implementierung bildet beobachtete Abläufe nach, ist aber keine vollständige Firmware-Spezifikation. Eine erfolgreiche GATT-Antwort bestätigt die Kommunikation auf Protokollebene, nicht die mechanische Wirkung des Motors.

## 10. Offene Fragen

- Funktion von `extra` und möglicher Bezug zur Rainbow-Funktion.
- Verhalten und UUID-Zuordnungen bei anderen Hardware- und Firmwareversionen.
- Aktualisierung von `total` beim Start oder Verlängern.
- Bedingungen für das Quittieren und Zurücksetzen tatsächlicher Schutzfehler.
- Notification-Verhalten, Hintergrundbetrieb und Wiederverbindung auf Android und iOS.
- Bedeutung des internen `setToDefault`-Aufrufs der Original-App.

## 11. Öffentliche Hintergrundquellen

- Niklas Bartsch führt Pauli & Co in seinem [Entwicklerportfolio](https://wirbauendeineapp.de/) als Kundenprojekt auf.
- Der [Projektbericht „Smart Motion – Federwiegen intelligent steuern“](https://niklasbartsch.de/smart-motion-federwiegen-intelligent-steuern/) vom 27. November 2024 beschreibt die App, Flutter, BLE, Timer und LED-Funktionen. Er erläutert nicht, wie Schutzfunktionen zwischen App und Firmware aufgeteilt sind.
- Eine öffentliche BLE-Spezifikation oder der vollständige Quellcode der Original-App wurde in den hier ausgewerteten Quellen nicht gefunden.

Diese Quellen dienen nur als Hintergrund und ersetzen keine technische Messung oder Sicherheitsbewertung.
