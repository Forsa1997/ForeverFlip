# ForeverFlip

**Beta 1.3.0 für WoW: Forever, Interface 16001.** Das deutschsprachige Addon sucht nach grüner Rüstung und Waffen mit zufälligem Namenszusatz, die sich im selben Auktionshaus weiterverkaufen lassen könnten.

Der große rote Knopf am unteren Fensterrand zeigt die nächste Aktion. Ein Klick bestätigt genau diese Aktion. Käufe und Auktionen kosten echtes Spielgold. Die Oberfläche verwendet die Vorlagen des WoW-Clients. Das Addon benötigt keine externen Dienste.

## Installation

1. WoW schließen. Auf GitHub **Code → Download ZIP** wählen und das Archiv entpacken.
2. Aus dem entpackten Repository nur den inneren Ordner `ForeverFlip` nach `World of Warcraft\_forever_\Interface\AddOns\` kopieren. Die Datei `ForeverFlip.toc` muss direkt im Ordner `AddOns\ForeverFlip\` liegen.
3. Bei einem Update den alten Addon-Ordner ersetzen und den WTF-Ordner beibehalten. Die bisherigen Buchungen bleiben erhalten.
4. WoW starten, das Addon in der Charakterauswahl aktivieren und das Auktionshaus öffnen. Mit `/ff` oder `/foreverflip` lässt sich das Fenster ein- und ausblenden.

## Erste Runde

| Ort | Was der Knopf anbietet |
| --- | --- |
| Auktionshaus | Grüne Ausrüstung scannen und den ersten Treffer anzeigen |
| Auktionshaus | Bei Bedarf den Preis aktualisieren, dann genau ein Stück zum angezeigten Sofortkaufpreis kaufen |
| Briefkasten | Das zugeordnete Stück abholen |
| Auktionshaus | Konkurrenz und Kaution prüfen, dann das Stück für acht Stunden einstellen |
| Briefkasten | Erlös abholen oder eine abgelaufene Auktion zurücknehmen |

Das Addon bewegt deinen Charakter nicht. Du öffnest Auktionshaus und Briefkasten selbst. Prüfe vor dem Kauf den Gegenstand und den Markt. Über „Überspringen“ gehst du zum nächsten Vorschlag. Bei einer Warnung kann WoW eine zusätzliche Bestätigung verlangen. Prüfe in diesem Fall auch den Dialog des Spiels. Benutze während eines Scans oder einer Aktion keine anderen Auktions- oder Postfunktionen.

## Preise und Handelsbuch

Die Voreinstellung beträgt 100 Gold Startkapital pro Markt, höchstens 5 Gold pro Stück, mindestens 35 % erwartete Rendite und 20 Silber kalkulierter Gewinn. Eine verlorene Kaution ist eingerechnet. Angebote garantieren keinen Verkauf. Bei knappen Vergleichsdaten können eigene abgeschlossene Flips als Preisgrenze dienen.

Eindeutig bestätigte Käufe und abgeholte Erlöse werden im Handelsbuch erfasst. Eine fehlende oder nicht eindeutig zuordenbare Bestätigung erfordert manuelle Kontrolle. Bei einem Timeout vor einem weiteren Klick immer zuerst Beutel, Post und eigene Auktionen prüfen. Die Hilfe mit allen Befehlen und Grenzen steht in [START-HIER.txt](ForeverFlip/START-HIER.txt).

## Entwicklung

Der Ordner `ForeverFlip` enthält den vollständigen Quellcode. Die Tests laufen aus dem Stammverzeichnis mit `lua5.1 ForeverFlip/Tests/test.lua`. Sie simulieren die WoW-Schnittstelle, den Scan, die Bestätigungen, die Post und die Buchhaltung. Ein Test im Live-Client steht noch aus. Bitte bei Fehlerberichten keine Accountdaten, gespeicherten Handelsbücher oder Namen anderer Spieler veröffentlichen.
