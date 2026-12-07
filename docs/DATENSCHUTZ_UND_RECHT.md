# Daten, Datenschutz und rechtlicher Rahmen

Stand: 7. Dezember 2026. Diese Übersicht beschreibt den im Repository geprüften App-Code. Sie ist keine Datenschutzerklärung, Rechtsberatung oder verbindliche Prüfung der tatsächlichen Laufzeitumgebung.

## Einordnung des Projekts

P&C Steuerung ist ein **nicht-kommerzieller, experimenteller Forschungs- und Entwicklungsprototyp** zur Untersuchung der lokalen BLE-Kommunikation mit einem Federwiegenmotor. „Forschungsprojekt“ ist eine Beschreibung des Entwicklungszwecks, keine behördliche Anerkennung und keine pauschale Ausnahme von Datenschutz-, Produktsicherheits-, Verbraucher- oder Haftungsvorschriften.

Die App ist weder vom Motorhersteller freigegeben noch als sichere Steuerung validiert. Ausschließlich beaufsichtigte Versuche an einer leeren Wiege; physischer Ausschalter muss erreichbar sein. Nicht mit einem Baby verwenden. Keine Verteilung oder Bereitstellung als gebrauchsfertige Steuerung ohne vorherige fachliche Prüfung der einschlägigen Anforderungen.

## Im Code feststellbare Datenverarbeitung

| Daten | Zweck und Umfang | Ablage / Weitergabe |
|---|---|---|
| Bluetooth-Scan-Ergebnisse: Gerätename, angebotene Dienst-UUIDs, Signalstärke und plattformspezifische Gerätekennung | Geräte in der Umgebung anzeigen, sortieren und verbinden. Die Kennung wird im Code nur für eine stabile Sortierung herangezogen. | Laufzeitdaten; keine eigene Datei- oder Serverablage im geprüften App-Code. Bluetooth- und Betriebssystemkomponenten verarbeiten die Daten ebenfalls. |
| GATT-Dienst-/Characteristic-UUIDs und Eigenschaften | Das unterstützte Geräteprofil erkennen; im Entwicklermodus diagnostisch anzeigen. | Im Arbeitsspeicher; Teil des manuellen Diagnoseexports. |
| Motor-/Lichtwerte und Zeitstempel | Bedienung, Zustandsprüfung und Fehleranzeige; maximal 300 Motorereignisse im Arbeitsspeicher. | Laufzeitdaten. Der manuelle Export umfasst Werte, Messzeitpunkte und Ereignisse. |
| Hersteller, Modell, Hardware- und Firmware-Version | Optionale Geräteidentifikation für Diagnose und Forschung; die Werte sind für die normale Bedienung nicht erforderlich. | Werden nur gelesen, wenn der Entwicklermodus beim Verbinden bereits aktiv ist und das Gerät die Angaben bereitstellt; nur im Arbeitsspeicher und im manuellen Diagnoseexport. |
| Diagnose-JSON | Fehlersuche und Reproduzierbarkeit. | Nur nach Nutzeraktion in die System-Zwischenablage kopiert. Danach kann es durch andere Apps, Synchronisierung oder die Nutzung der Zwischenablage weiterverarbeitet werden. |

Im geprüften Quellcode sind keine Konten, Analyse-/Werbe-SDKs, App-eigenen Netzwerk-Uploads oder dauerhaften lokalen Einstellungen erkennbar. Das ist keine Aussage über das Verhalten des Betriebssystems, der Flutter-/BLE-Plattformkomponenten, Tastatur-/Zwischenablage-Dienste oder später ergänzter Abhängigkeiten. Auch Absturzberichte des Betriebssystems sind nicht durch diese Prüfung abgedeckt.

## Datenminimierung

Für den Kernbetrieb benötigt die App Bluetooth-Suchergebnisse und -Verbindung sowie die für Zustandsanzeige und ausdrücklich freigegebene Bedienung erforderlichen BLE-Werte. Geräteinformationen wie Hersteller und Firmware, vollständige GATT-Profile, Rohdiagnose und Zeitreihen sind Forschungs-/Fehlersuchdaten, nicht Voraussetzung der normalen Bedienung. Geräteinformationen werden deshalb nur bei bereits vor dem Verbinden aktiviertem Entwicklermodus gelesen. Scan- und GATT-Daten sollten nicht länger als erforderlich verarbeitet werden. Diagnoseexporte nur gezielt erstellen, vor dem Teilen prüfen und unnötige Gerätekennungen, Namen, Zeitstempel oder Messwerte entfernen.

Android deklariert Bluetooth-Scan-/Verbindungsberechtigungen; für ältere Android-Versionen ist zusätzlich eine Standortberechtigung bis API 30 eingetragen. `neverForLocation` erklärt die Scan-Nutzung, beweist aber nicht, dass Bluetooth-Daten niemals Rückschlüsse auf einen Standort zulassen. iOS deklariert den Bluetooth-Nutzungszweck. Die konkrete Systemberechtigungsanzeige hängt von Plattform und Version ab.

## Datenschutzrechtliche Hinweise (EU/Deutschland)

Ob BLE-Gerätenamen, Gerätekennungen oder Messdaten personenbezogene Daten sind, hängt davon ab, ob sie sich einer identifizierten oder identifizierbaren natürlichen Person zuordnen lassen. Sobald personenbezogene Daten verarbeitet werden, sind insbesondere Zweck, Rechtsgrundlage, Transparenz, Datenminimierung, Speicherbegrenzung und angemessene Sicherheit nach der DSGVO zu prüfen. Die Forschungszweck-Regelungen (u. a. Art. 89 DSGVO) sind keine automatische Ausnahme und setzen geeignete Garantien voraus.

Diese Codeprüfung ersetzt keine projektbezogene Datenschutzprüfung. Bei Versuchen mit Teilnehmenden, systematischer Datenerhebung, Veröffentlichung oder Weitergabe ist vorab zu klären, wer Verantwortlicher ist, welche Rechtsgrundlage gilt, welche Informationen Betroffene erhalten müssen und ob Einwilligung, Löschfristen, Zugriffsschutz oder eine Datenschutz-Folgenabschätzung erforderlich sind. Keine Daten von Kindern oder Versuchspersonen ohne gesondertes Schutz- und Einwilligungskonzept erfassen.

## Produkt- und Sicherheitsrecht

Die Bezeichnung „Forschung“, „Prototyp“ oder „nicht-kommerziell“ schafft für sich allein keine Ausnahme von zwingenden Vorschriften. Ob und welche Produktvorschriften auf diese App, ihre Verteilung oder die Kombination mit dem Motor anwendbar sind, hängt unter anderem von Zweckbestimmung, Bereitstellung und konkretem Einsatz ab und muss vor einer Veröffentlichung fachkundig bewertet werden. In Betracht kommen insbesondere Produktsicherheits- und Produkthaftungsrecht; bei einer Bereitstellung auf dem EU-Markt ist die Anwendbarkeit der EU-Produktsicherheitsverordnung (GPSR) und einschlägiger Spezialvorschriften zu prüfen.

Es gibt keine Sicherheitsfreigabe, Risikoanalyse oder Konformitätsbewertung für die App als Motorsteuerung. Der sichtbare Testmodus, BLE-Schreibbestätigungen und dokumentierte Einzeltests sind kein Ersatz dafür. Kein Einsatz mit einem Baby.

## Haftungshinweis

Die README weist auf die Nutzung auf eigene Gefahr hin und erklärt, dass eine Haftung für Schäden durch Nutzung, Fehlbedienung oder Fehlfunktionen nur im gesetzlich zulässigen Umfang ausgeschlossen werden soll. Ein pauschaler Ausschluss „sämtlicher Haftung“ wäre keine verlässliche Formulierung: Zwingende Haftung, insbesondere für Vorsatz, grobe Fahrlässigkeit, Schäden an Leben, Körper oder Gesundheit und nach dem Produkthaftungsgesetz, bleibt unberührt. Ob ein Haftungshinweis im konkreten Zusammenhang wirksam ist, hängt unter anderem davon ab, ob er nur Projektinformation oder eine vertragliche Klausel ist und wer die App wem bereitstellt. Vor Veröffentlichung oder Einbindung in Nutzungsbedingungen juristisch prüfen lassen.

## Referenzen

- [DSGVO – Verordnung (EU) 2016/679, insbesondere Art. 5, 6 und 89 (EUR-Lex)](https://eur-lex.europa.eu/eli/reg/2016/679/oj?locale=de)
- [Verordnung (EU) 2023/988 über die allgemeine Produktsicherheit (EUR-Lex)](https://eur-lex.europa.eu/eli/reg/2023/988/oj?locale=de)

Rechtslage und technische Umsetzung können sich ändern. Vor externer Verteilung oder einem Forschungsprojekt mit Teilnehmenden eine aktuelle Prüfung durch Datenschutz- und Produktsicherheitsfachleute einholen.
