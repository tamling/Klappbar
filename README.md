# Klappbar

Klappbar räumt die Menüleiste deines Macs auf. Symbole, die du selten brauchst, wandern in einen kleinen Ordner in der Leiste. Ein Klick auf den Ordner zeigt sie wie ein Ordner im Dock.

![Menüleiste mit allen Symbolen und darunter aufgeräumt mit dem Ordner](docs/images/leiste.png)

> **Stand:** Version 1.2 wurde noch nicht auf einem Mac kompiliert oder getestet. Alle Bilder hier sind nach den Maßen im Code nachgestellt und zeigen erfundene Apps. Echte Screenshots folgen nach dem ersten Lauf.

## Voraussetzungen

- macOS 27. Die App startet laut Konfiguration ab macOS 14, kann dort aber nichts ausblenden.
- Xcode zum Kompilieren. Eine fertige App zum Herunterladen gibt es noch nicht.

In der Beta von macOS 27.4 blockiert Apple das Ausblenden ([Bericht bei Hidden Bar](https://github.com/consolelabs/hidden/issues/646)). Klappbar nutzt dieselbe Schnittstelle und funktioniert dort deshalb voraussichtlich auch nicht.

## Installieren

1. Beende andere Apps, die die Menüleiste verwalten, zum Beispiel Thaw oder Hidden Bar.
2. Führe im Terminal aus:

   ```bash
   git clone https://github.com/tamling/Klappbar.git
   bash Klappbar/build.sh
   ```

Das Skript kompiliert die App, legt sie nach `/Applications` und startet sie. Eine ältere Klappbar-Version dort wird ersetzt. Klappbar muss in `/Applications` bleiben, sonst blendet macOS auch den Ordner selbst aus.

Beim ersten Start öffnet sich die Auswahl von selbst. Schalte dort die Apps aus, die in den Ordner sollen.

## Bedienung

| Aktion | Ergebnis |
| --- | --- |
| Klick auf den Ordner | zeigt die ausgeblendeten Apps |
| Klick auf eine App im Ordner | klappt das Menü der App auf oder startet sie |
| Rechtsklick oder ⌃-Klick auf den Ordner | öffnet die Einstellungen |
| ⌘ halten und ein Symbol ziehen | links vom Ordner wird es ausgeblendet, rechts davon bleibt es sichtbar |

### Apps öffnen

![Geöffneter Ordner in der Ansicht Fächer](docs/images/ordner.png)

Läuft die App schon, erscheint ihr Symbol kurz in der Leiste und ihr Menü klappt auf. Danach verschwindet es wieder. Läuft sie nicht, ist ihr Symbol blass und ein Klick startet sie.

Das Aufklappen braucht die Freigabe „Bedienungshilfen“. Ohne sie öffnet ein Klick die App ganz normal. Bei reinen Menüleisten-Apps siehst du dann oft nichts.

### Ansichten

![Die Ansichten Fächer, Gitter und Liste nebeneinander](docs/images/ansichten.png)

**Automatisch** zeigt bis fünf Apps den Fächer und ab sechs das Gitter.

### Einstellungen

![Menü nach einem Rechtsklick auf den Ordner](docs/images/menue.png)

- **Ordner** zeigt in der Menüleiste ein Ordner-Symbol, **Stapel** die Symbole der ersten drei ausgeblendeten Apps.
- **Apps auswählen …** öffnet die Auswahl mit den Schiebern.
- **Symbole ausklappen** zeigt vorübergehend wieder alles in der Leiste.

### Apps auswählen

![Auswahl mit den Ordnern Ausgeblendet und Sichtbar und einem Schieber pro App](docs/images/auswahl.png)

Schieber an heißt sichtbar, Schieber aus heißt ausgeblendet. Die App wandert dabei in den anderen Ordner. Ein oranges Ausrufezeichen bedeutet, dass die App nicht aus `/Applications` läuft. macOS blendet sie dann eingeklappt immer aus.

## Rechte

Klappbar kommt ohne Bildschirmaufnahme und Netzwerkzugriff aus. Die einzige Freigabe ist freiwillig:

| Funktion | Ohne Freigabe | Mit „Bedienungshilfen“ |
| --- | --- | --- |
| Ausblenden, Schieber, Apps starten | ja | ja |
| Menü einer laufenden App aufklappen | nein | ja |
| Ausblenden durch ⌘-Ziehen | nein | ja |
| Liste in der Auswahl | alle laufenden Apps | nur Apps mit Symbol in der Leiste |
| Klick auf die Uhr, solange eingeklappt ist | klappt erst die Leiste aus, der zweite Klick öffnet die Mitteilungszentrale | öffnet die Mitteilungszentrale |

Du erteilst sie in der Auswahl über **⌘-Ziehen erlauben …**. Nach jedem neuen Kompilieren musst du sie eventuell erneut erteilen.

## Bekannte Grenzen

- Das Ausblenden nutzt eine private Schnittstelle von Apple. Jedes macOS-Update kann sie ändern.
- Symbole von macOS selbst, etwa WLAN oder Uhr, lassen sich nicht einzeln ausblenden.
- Solange Symbole ausgeblendet sind, versteckt macOS auch einige eigene, darunter Fokus und „Jetzt läuft“ ([Details bei Hidden Bar](https://github.com/consolelabs/hidden/blob/develop/docs/macos27-known-limits.md)).

## Deinstallieren

Wähle in der Auswahl **Beenden** und lege `Klappbar.app` aus „Programme“ in den Papierkorb. Beim Beenden erscheinen alle Symbole wieder.

## Herkunft und Lizenz

Die Idee und die Anbindung an die Sichtbarkeitsfunktion von macOS (`Sources/HBNativeVisibilityShim.h` und `.m`) stammen von [Hidden Bar](https://github.com/consolelabs/hidden). Dieser Teil steht unter der MIT-Lizenz, siehe [LICENSE-HiddenBar.txt](LICENSE-HiddenBar.txt).
