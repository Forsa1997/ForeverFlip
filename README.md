# ForeverFlip

**Beta 1.9.2 für WoW: Forever, Interface 16001.** Das deutschsprachige Addon sucht nach grüner Ausrüstung mit zufälligem Namenszusatz und nach grünen Zauberstäben. Es schlägt Käufe zum Weiterverkauf im selben Auktionshaus vor.

Der große rote Knopf am unteren Fensterrand zeigt die nächste Aktion. Ein Klick bestätigt genau diese Aktion. Käufe und Auktionen kosten echtes Spielgold. Die Oberfläche verwendet die Vorlagen des WoW-Clients. Das Addon benötigt keine externen Dienste.

## Version 1.9.2 · Fehlende Stücke oder Preise nach der Abholung

Im Auktionshaus öffnet **Verkaufen** oder `/ff verkaufen` eine Liste mit Einkauf, ursprünglichem Planpreis und Status. Auch im Easy-Modus blätterst du mit den Pfeilen oder dem Mausrad durch jeweils sechs Zeilen. **Wählen** holt ein anderes verfügbares Stück nach vorn. Die rote Taste bestätigt nur die jeweils angezeigte Aktion.

- Die Liste zeigt gespeicherte Preise auch dann, wenn ein Stück noch gesperrt ist oder im Beutel fehlt. Ein fehlender Planpreis wird nur aus der letzten eindeutigen Kaufbuchung des offenen Stücks übernommen. **fehlt** bedeutet, dass dafür kein eindeutiger Preis vorliegt.
- Zusätzliche ungebundene grüne Waffen und Rüstungsteile ohne passenden Grundgegenstand im offenen Bestand können hier mit **–** erscheinen. Prüfe Charakter, Markt und Handelsbuch. Diese Zeilen geben keinen Verkauf frei. Bei gleichem Grundgegenstand prüfe den Zusatz und den Hinweis am vorhandenen Auftrag.
- Ein später verfügbarer Kauf hat Vorrang vor dem automatischen Suchlauf. Nach einer Zeitüberschreitung beim Einkauf bleibt die konkrete Auktionsnummer in derselben Spielsitzung noch 120 Sekunden für eine verspätete Bestätigung vorgemerkt. Ein fehlendes Ereignis allein erzeugt keine Buchung.
- Beim manuellen Abholen einer abgelaufenen Auktion erkennt das Addon die Rückgabe, wenn es den eindeutigen Rückbrief, dessen Verschwinden und das neu hinzugekommene Stück mit identischem Link beobachtet. Dann erfasst es die verlorene Kaution einmal und behält den Planpreis. Bereits früher manuell entnommene Rücksendungen ohne Nachweis bitte im AH kontrollieren.
- `/ff diagnose` funktioniert auch während der Wartezeit auf eine Bestätigung und zeigt die aktuell laufende Aktion. Bitte vor einem erneuten Versuch die eigenen Auktionen prüfen.

## Normale Postabholung ab Version 1.9.1

Manuelle Abholung im normalen WoW-Briefkasten oder über andere Post-Addons wird beobachtet. Wenn eine eindeutige Auktionsrechnung zu einem bekannten Kauf verschwindet und das passende neue Beutelstück erscheint, wird seine Stückkennung gespeichert. Auch wenn WoW den Namenszusatz im Beutelschlüssel nicht vollständig liefert, kann ein eindeutig übereinstimmender Post- und Beutel-Link die Zuordnung bestätigen. Es wird dabei weder Post entnommen noch Gold ausgegeben.

Bereits vor diesem Update manuell abgeholte Gegenstände: AH öffnen und „Verkaufen“ wählen. Wenn das Stück ohne gespeicherte Kennung nur über den vollständigen Namen zugeordnet werden kann, bestätige **Beutelstück zuordnen und prüfen** einmalig. Danach wird der ursprünglich gespeicherte Preis zum Einstellen angeboten. Abweichende Itemlevel, widersprüchliche Schlüssel, doppelte Stücke oder nicht eindeutige Rechnungen werden nicht automatisch zugeordnet. Die Diagnose zeigt die Gründe.

## Neu in 1.9: Easy-Modus und vollständiger Flip-Ablauf

1. **Auktionshaus öffnen:** Die Suche startet automatisch (standardmäßig alle 120 Sekunden, sofern kein Kauf oder Verkauf auf eine Bestätigung wartet). Geprüfte Treffer erscheinen während des Scans. Ein klarer Button zeigt den nächsten Kauf inklusive Kosten, Ziel und Gewinn.
2. **Kaufen:** Pro Klick genau einen überprüften Deal. Der Filter bevorzugt bekannte sinnvolle Namenszusätze und Zauberstäbe. Eigenes Handelsjournal und historische Preisbeobachtungen beeinflussen Preisabschlag und Rangfolge; der Lernwert schätzt anhand bestätigter Verkäufe, verlorener Kautionen, Dauer und überfälligem Bestand den Gewinn pro Tag. Angebotspreise allein gelten nicht als Verkäufe.
3. **Briefkasten öffnen:** Nur eindeutig passende eigene Auktionspost wird vorgeschlagen. Ein Klick holt den nächsten Gegenstand oder Erlös ab. Die Zahl der passenden Briefe und der vorgesehene Preis sind sichtbar.
4. **Wieder ins AH:** Die eindeutig zugeordneten abgeholten Stücke haben Vorrang. Ihre Verkaufsprüfung startet automatisch; der rote Button bietet den **ursprünglich gespeicherten Zielpreis** an, auch bei billigeren Konkurrenzangeboten. Eine Warnung informiert über Konkurrenz oder geringe Marge. Nichts wird ohne Klick eingestellt.
5. **Ältere Käufe:** „Verkaufen“ prüft den Bestand ohne neuen Marktscan. Bei einer alten Buchung ohne Auftrag, aber mit eindeutig gespeichertem Zielpreis und genau einem passenden Beutelstück, kann „Alten Kauf zuordnen“ den Auftrag wiederherstellen. Der ursprüngliche Einkauf und Zielpreis bleiben unverändert. Ohne gespeicherten Preis oder bei mehrdeutigen Items gibt es keine automatische Zuordnung oder Preis-Erfindung.

Unter **Optionen** stehen Kapital, Einkaufslimit, Mindestgewinn, Rendite, Stufenbereich, mehrere Komma-getrennte Suffixe, bevorzugte Suffixe und Scanintervall (60–900 Sekunden) zur Verfügung. Mit **Experte** erscheinen zusätzlich Handelsbuch, Auswertung und Marktwechsel. Die Auto-Suche kann für den aktuellen AH-Besuch pausiert oder dauerhaft in den Optionen deaktiviert werden.

Käufe, jede Postabholung und jede Auktion sind weiterhin ausdrückliche einzelne Aktionen des Spielers. Die automatische Suche prüft nur Preise und respektiert die vorhandenen AH-Anfragelimits. Nicht parallel andere AH-Abfragen auslösen; dafür die Suche pausieren. Die Prognosen garantieren keinen Verkauf.

## Installation

1. WoW schließen. Auf GitHub **Code → Download ZIP** wählen und das Archiv entpacken.
2. Aus dem entpackten Repository nur den inneren Ordner `ForeverFlip` nach `World of Warcraft\_forever_\Interface\AddOns\` kopieren. Die Datei `ForeverFlip.toc` muss direkt im Ordner `AddOns\ForeverFlip\` liegen.
3. Bei einem Update den alten Addon-Ordner ersetzen und den WTF-Ordner beibehalten. Die bisherigen Buchungen bleiben erhalten.
4. WoW starten, das Addon in der Charakterauswahl aktivieren und das Auktionshaus öffnen. Mit `/ff` oder `/foreverflip` lässt sich das Fenster ein- und ausblenden.

## Vom Briefkasten ins Auktionshaus

Öffne nach dem Abholen mit demselben Charakter den passenden Markt. Für einen bestätigten Kauf im Beutel erscheint die Verkaufsprüfung direkt am roten Knopf. **Verkaufen** oben oder `/ff verkaufen` öffnet die Beutelübersicht auch nach einem Scan. Dafür ist kein neuer Marktscan nötig. Der Wechsel beendet eine laufende Suche.

1. Bei manueller Abholung den Namen und Zusatz kontrollieren und nur das eigene Stück zuordnen.
2. Preis und Kaution prüfen lassen. Der gespeicherte Planpreis bleibt unverändert. Erst **8 h einstellen** erteilt den Auftrag. Eine Warnung des Spiels kann einen weiteren Klick erfordern.
3. Nach der AH-Bestätigung folgt das nächste Stück. **Später** überspringt nur ein Item. **Verkaufen** holt zurückgestellte Stücke wieder in die Auswahl.

Bei fehlender Zuordnung zeigt `/ff diagnose` den Status je Kauf, auch ohne Scan. Verkäufe erfordern einen gespeicherten Auftrag. Bei fehlender Kaufbestätigung oder mehreren identischen Stücken bitte im normalen AH prüfen. Ein älterer Journal-Kauf mit eindeutig gespeichertem Zielpreis kann ausdrücklich einem eindeutigen Beutelstück zugeordnet werden. Ein Klick auf **Verkauf buchen** im Handelsbuch dient nur der Abrechnung eines bereits erfolgten Verkaufs.

## Schneller zum ersten Kauf

Ab Version 1.7 erscheinen bestätigte Treffer schon während der Einzelprüfungen. Du kannst direkt mit dem roten Knopf kaufen oder überspringen. **Stopp** beendet die restlichen Abfragen und behält die bereits geprüften Treffer. Der Scan kauft selbst nichts.

ForeverFlip lädt die AH-Seiten nacheinander, sobald das Spiel weitere Anfragen erlaubt. Es wartet nur auf fehlende Gegenstandsdaten. Die Auswertung läuft in kleinen Schritten über mehrere Bilder. Das Addon sendet höchstens 90 eigene Einzelabfragen pro gleitender Minute. Bei zwei aufeinanderfolgenden Zeitüberschreitungen in der Einzelprüfung endet der Scan vorzeitig.

Mit `/ff diagnose` siehst du die Zeiten für das Laden der AH-Seiten, die Auswertung und die Einzelprüfungen. „Erster Treffer“ misst die Zeit bis zur ersten geprüften Kaufgelegenheit. Die kurze Klicksperre nach einem Angebotswechsel kommt noch dazu.

## Welche Klassen kommen als Käufer infrage?

Über dem Kaufknopf siehst du die vermutete Zielgruppe. ForeverFlip vergleicht den Bonus mit dem Waffentyp oder der Rüstungsart und der benötigten Stufe. Die Reihenfolge berücksichtigt alle neun Klassen, unabhängig von deiner eigenen Figur. Das ist eine Einschätzung der Eignung. Das Auktionshaus nennt keine Käuferklassen.

- Ein Zauberstab mit Schattenbonus kommt für Hexenmeister und Priester infrage. Ein Zauberstab mit reinem Stärkebonus fällt aus der Auswahl.
- Bei grünen Zauberstäben zählt auch der angezeigte Schaden pro Sekunde, sofern WoW ihn liefert. Bis einschließlich Stufe 30 erhalten sie beim Sortieren einen zusätzlichen Punkt.
- Ein grüner Zauberstab ohne Zufallszusatz braucht einen zweiten identischen Sofortkauf oder mindestens drei vergleichbare eigene Abschlüsse desselben Grunditems. Es gibt keinen pauschalen Aufschlag für Waffen.
- Die eigene Bilanz beeinflusst die Reihenfolge. Ähnliche offene Stücke ab 48 Stunden bremsen weitere Käufe. Der Tooltip zeigt, wie viele passende Flips innerhalb von 48 Stunden Gewinn gebracht haben.

Die Klassenregeln orientieren sich an der [Ausrüstungstabelle für Forever](https://www.wofwforever.com/en/guides/wow-forever-loot-rolls/) und an Levelguides für [Priester](https://mobalytics.gg/wow-forever/classes/priest-leveling-guide-yumytv) und [Hexenmeister](https://mobalytics.gg/wow-forever/classes/warlock-leveling-guide). Gewichtung, Zeitfenster und Schwellen sind eigene Annahmen. Die Regeln stehen in [ClassFit.lua](ForeverFlip/ClassFit.lua).

## Mehrere Einkäufe pro Scan

Scanne einmal und bestätige auf dem roten Knopf den ersten Sofortkauf. Nach der passenden Bestätigung vom Auktionshaus verschwindet nur das gekaufte Stück. Der Knopf zeigt den nächsten passenden Kauf an. Prüfe den Namen und den Preis vor jedem Klick. Über **Überspringen** lässt du einen Vorschlag aus.

Die untere Zeile zeigt die Zahl der Käufe, die Ausgaben dieses Scans, die Kautionsreserve und die übrigen Treffer. Das Addon aktualisiert bei Bedarf den Preis des nächsten Angebots. Ein Preiswechsel benötigt eine neue Bestätigung. Solange eine Serverantwort aussteht, bleibt der Knopf gesperrt. Du kannst jederzeit aufhören und alle Käufe am Briefkasten nacheinander abholen.

Pro exakter Variante (Item-ID, Itemlevel und Zusatz-ID) bleibt ein Stück gleichzeitig offen. Andere Varianten und andere Gegenstände können direkt folgen. Für jedes noch einzustellende Stück mit bekannter Kaution hält das Addon zwei Kautionen im Budget frei.

## Erste Runde

| Ort | Was der Knopf anbietet |
| --- | --- |
| Auktionshaus | Grüne Ausrüstung scannen und den ersten Treffer anzeigen |
| Auktionshaus | Je Klick ein Angebot zum angezeigten Sofortkaufpreis kaufen, bis du fertig bist |
| Briefkasten | Das zugeordnete Stück abholen |
| Auktionshaus | Konkurrenz und Kaution prüfen, dann das Stück für acht Stunden einstellen |
| Briefkasten | Erlös abholen oder eine abgelaufene Auktion zurücknehmen |

Das Addon bewegt deinen Charakter nicht. Du öffnest Auktionshaus und Briefkasten selbst. Prüfe vor dem Kauf den Gegenstand und den Markt. Über „Überspringen“ gehst du zum nächsten Vorschlag. Bei einer Warnung kann WoW eine zusätzliche Bestätigung verlangen. Prüfe in diesem Fall auch den Dialog des Spiels. Benutze während eines Scans oder einer Aktion keine anderen Auktions- oder Postfunktionen.

## Was ein Suffix wert sein kann

Ausgangspunkt ist [Auctioneer Salary, 4:29](https://www.youtube.com/watch?v=HNIcYHuO3I0&t=269s). Der Autor beschreibt [bei 9:47](https://www.youtube.com/watch?v=HNIcYHuO3I0&t=587s), wie er aus bezahlten Preisen Faktoren ableitet. Die Tabelle stammt aus seinem damaligen Markt. Die Abschläge, Grenzwerte und Lernregeln sind eigene Annahmen für ForeverFlip.

- Bei drei direkten Vergleichsitems oder drei eigenen vergleichbaren Abschlüssen haben deren Preise Vorrang.
- Auch ein einzelnes ähnliches Angebot, ein zweites identisches Stück oder andere Zusätze desselben Grunditems können jetzt für eine Schätzung reichen. Ohne Preisbasis gibt es keine Kaufempfehlung.
- Die Tabelle in [Suffix.lua](ForeverFlip/Suffix.lua) unterscheidet Stoff, Leder, schwere Rüstung und Platte. Für Waffen gelten keine Rüstungsfaktoren. Der erste Zuschlag ist halbiert und der Startfaktor auf 3× begrenzt. Ab drei geeigneten Verkäufen fließt der eigene Median ein. Ab acht ersetzt er den Startfaktor, gedeckelt auf 5×.
- Bewege die Maus auf ein Angebot, um Quelle, Abschlag und gegebenenfalls den Faktor zu sehen. Bei null Treffern siehst du die Zähler direkt im Fenster. `/ff diagnose` zeigt sie im Chat.

## Preise und Handelsbuch

Die Voreinstellung beträgt 100 Gold Startkapital pro Markt, höchstens 5 Gold pro Stück, mindestens 15 % erwartete Rendite und 20 Silber kalkulierter Gewinn. Eine verlorene Kaution ist eingerechnet. Angebote garantieren keinen Verkauf. Bei knappen Vergleichsdaten können eigene abgeschlossene Flips als Preisgrenze dienen.

Eindeutig bestätigte Käufe und abgeholte Erlöse werden im Handelsbuch erfasst. Eine fehlende oder nicht eindeutig zuordenbare Bestätigung erfordert manuelle Kontrolle. Bei einem Timeout vor einem weiteren Klick immer zuerst Beutel, Post und eigene Auktionen prüfen. Die Hilfe mit allen Befehlen und Grenzen steht in [START-HIER.txt](ForeverFlip/START-HIER.txt).

## Entwicklung

Der Ordner `ForeverFlip` enthält den vollständigen Quellcode. Die Tests laufen aus dem Stammverzeichnis mit `lua5.1 ForeverFlip/Tests/test.lua`. Sie simulieren die WoW-Schnittstelle, den Scan, die Bestätigungen, die Post und die Buchhaltung. Der Befehl `lua5.1 ForeverFlip/Tests/test.lua benchmark` simuliert 6.000 Einträge, 100 pro Seite, bei 60 Bildern pro Sekunde und 120 ms Antwortzeit je Anfrage. Der Test misst die simulierte Wartezeit. Im Spiel hängen die Zeiten von Marktgröße, Cache, Framerate und Serverauslastung ab. Version 1.9 besteht 7.359 simulierte Prüfungen einschließlich Altbestandsverkauf zum ursprünglichen Zielpreis, automatischer Suche, Optionen und expliziter Einzelbestätigung. Der Benchmark umfasst weiterhin 6.000 Angebote. Ein Test im Live-Client steht noch aus. Bitte bei Fehlerberichten keine Accountdaten, gespeicherten Handelsbücher oder Namen anderer Spieler veröffentlichen.
