# Kaffee-Rechner – Konzept (final)

Private Web-App für den Haushalt (2 Personen). Aufruf über einen NFC-Tag an der Kaffeemaschine. Nach Auswahl von Bohne, Getränk, Stil und Tasse zeigt sie Mahlgrad, Dosis, Ziel-Yield und Milch- bzw. Wassermenge an. Dazu gehört eine gemeinsame Bohnen-Datenbank.

Stand: 2026-12-11 (feste Rezepte mit automatischer Tassenzuweisung).

## Setup (Hardware)

- Siebträger: Bezzera BZ10
- Mühle: G-iota DF54, stufenlos. Kleinere Zahl = feiner.
- Dosis konfigurierbar: Doppelsieb **17 g**, Single-Sieb **11.5 g** (Startwert; 11 g lief zu schnell, 12 g zu langsam)
- Waage mit Zeitanzeige vorhanden. **Kein Timer, keine Waagen-Integration** in der App.
- Diverse Tassen mit unterschiedlichem Volumen

## Kernentscheidungen

### Aufruf und Zugriff
- **Ein** NFC-Tag (NTAG213/215) an der Maschine, enthält nur die App-URL mit geheimem Token (z. B. `#k=...`).
- Das Token wird beim ersten Aufruf pro Handy im localStorage gespeichert. **Kein Login.**
- Keine Tags an den Tassen. Die Tasse wird **per Bild** gewählt.

### Ablauf in der App
1. Bohne wählen (nur Bohnen mit aktiver Packung, als Fotos; zuletzt verwendete vorausgewählt)
2. Getränk und Stil wählen (Italienisch / Australisch)
3. Tasse wählen: nur die zum Rezept passenden Tassen (automatisch aus dem Volumen), als Bilder, Standardtasse vorausgewählt
4. Ergebnis: Mahlgrad (mit **+/-**), Dosis, Ziel-Yield, Milch kalt + Schaum-Anweisung bzw. Heisswasser
5. **"Gemacht"** loggt den Bezug und speichert den Mahlgrad (siehe unten)

### Feste Rezepte, Tassen werden zugewiesen (geändert 2026-12-11)
Jedes Rezept hat ein festes Verhältnis Espresso : kalte Milch bzw. Wasser und damit ein festes Volumen. Die Tasse bestimmt die Milchmenge nicht mehr. Welche Tassen zu einem Rezept passen, rechnet die App aus dem Tassenvolumen (bis Rand):

```
Y_ref       = Dosis(Sieb) x grösste Stil-Ratio            (Italienisch: 34 g doppel, 23 g single)
Flüssig     = Y_ref x Verhältnis                          (kalte Milch bzw. Wasser, fix, auch bei Australisch)
V_Rezept    = Y_ref + Flüssig x Schaumfaktor              (Schaumfaktor 1 bei Wasser)
passt       = Mindestfüllung x V_Tasse <= V_Rezept <= Füllgrad x V_Tasse
```

- Obergrenze (Füllgrad, global 0.9) ist hart: Überlaufen lässt sich auch manuell nicht zulassen.
- Untergrenze (Mindestfüllung pro Rezept) ist weich: pro Tasse manuell "zulassen" oder "ausblenden".
- Standardtasse pro Rezept: automatisch die knappste passende Tasse, manuell überschreibbar.
- Sehr grosse Tassen: Rezepte werden nicht hochskaliert. Passt keines, zeigt die App "zu gross für alle Getränke"; dann manuell zulassen oder ein eigenes Rezept anlegen (z. B. Americano lang).
- Milch/Wasser bei Australisch: gleiche Menge wie Italienisch (entschieden 2026-12-11), das Getränk wird etwas kleiner und kräftiger.

### Stil und Yield
- **Yield = Dosis x Ratio**, Ratio pro Stil gespeichert, Dosis aus `einstellungen` je nach Sieb.
- Single-Sieb: gleicher Mahlgrad wie Doppelsieb, Feinjustierung über die Dosis statt über einen zweiten Offset.
- **Italienisch:** Ratio 1:2.0 (Platzhalter), Basis-Mahlgrad
- **Australisch:** Ratio 1:1.3 (Platzhalter, Quellen: 1:1 bis 1:1.5), Mahlgrad = **Basis − Ristretto-Offset der Bohne**
- Offset in Skalenzahlen, Default 1 (Erfahrung: 1, max. 2 feiner).

### Mahlgrad-Pflege
- Format: Dezimalzahl mit bis zu 2 Nachkommastellen (z. B. 12.75). +/- auf dem Ergebnis-Screen in Schritten von 0.25 (in den Einstellungen änderbar). Viertelschritte sind an der DF54 schwer abzulesen, machen laut Erfahrung aber einen Unterschied.
- Gespeichert wird immer der **Basis-Mahlgrad** (Italienisch) an der Packung, mit Datum ("letzter funktionierender Wert").
- "Gemacht" bei **Italienisch**: angezeigter Wert wird neuer Basis-Mahlgrad der Packung.
- "Gemacht" bei **Australisch**: Basis bleibt, der Offset der Bohne wird neu berechnet: `Offset = Basis − verwendeter Wert`.
- Startwert einer neuen Packung = letzter Basis-Mahlgrad der letzten Packung **derselben** Bohne. Kein Ableiten aus "ähnlichen" Bohnen.

### Shot-Log light (vorgezogen 2026-12-05)
- "Gemacht" bleibt ein Tipp. Darunter ein zugeklapptes, freiwilliges "Details" mit Yield (g), Zeit (s), Geschmack und Notiz.
- Yield, Zeit und Geschmack über horizontale Räder. Geschmack 7 Stufen: sehr sauer, sauer, leicht sauer, gut, leicht bitter, bitter, sehr bitter.
- Ein Rad zählt erst als erfasst, wenn es gedreht oder angetippt wurde. Sonst bleibt der Wert leer, nichts wird erfunden.
- Details lassen sich nachtragen (z. B. Geschmack nach dem Trinken): "Details nachtragen" nach Gemacht oder im Verlauf der Bohne.
- Bohnen-Ansicht zeigt den Mahlgrad-Verlauf: Datum, Mahlgrad, Getränk/Stil, Packung, Röstalter, Details.
- Ergebnis zeigt klein den letzten Bezug dieser Bohne (bevorzugt gleicher Stil).
- Keine Pflicht, keine Erinnerung.

### Milch und Wasser
```
Milch_kalt  = Y_ref x Verhältnis + Rest (~15 ml, global), auf 5 ml aufgerundet
Heisswasser = Y_ref x Verhältnis, auf 5 ml gerundet
```
Die frühere Formel "Nutzvolumen − Yield" entfällt (2026-12-11).

### Rezepte: feste Verhältnisse (recherchiert und freigegeben 2026-12-11)
Verhältnis = kalte Milch bzw. Wasser pro Teil Espresso, bezogen auf Y_ref. Tassengrenzen bei Füllgrad 0.9. Details und Quellen: Vorschlag vom 2026-12-11 (Claude Doc).

| Rezept | Sieb | Verhältnis | Schaumfaktor | Volumen (ml) | Tasse bis Rand (ml) | Mindestfüllung |
|---|---|---|---|---|---|---|
| Espresso | single | – | – | 23 | 26–92 | 0.25 |
| Espresso Macchiato | single | 1 : 0.4 | 1.5 | 37 | 42–123 | 0.30 |
| Doppio | doppel | – | – | 34 | 38–136 | 0.25 |
| Cortado | doppel | 1 : 1 | 1.05 | 70 | 78–116 | 0.60 |
| Flat White | doppel | 1 : 3 | 1.1 | 146 | 163–243 | 0.60 |
| Cappuccino | doppel | 1 : 2.5 | 1.35 | 149 | 166–248 | 0.60 |
| Americano | doppel | 1 : 4 (Wasser) | – | 170 | 189–283 | 0.60 |

Quellen Macchiato und Verhältnisse: [La Marzocco – Espresso Drinks](https://home.lamarzoccousa.com/the-beginners-guide-to-espresso-drinks-2/), [Barista Hustle – Cappuccino](https://baristahustle.com/glossary/cappuccino), [Perfect Daily Grind 2026](https://perfectdailygrind.com/2026/07/standardise-size-of-coffee-milk-drinks-flat-white/), [Coffee Hero](https://coffeehero.com.au/blogs/news/cortado-vs-flat-white-size-ratio-taste-compared), [CoffeeGeek – Macchiato](https://coffeegeek.com/guides/howtos/modern-macchiato-how-to/), [CoffeeGeek – Americano](https://www.coffeegeek.com/guides/americano), [Wikipedia – Caffè macchiato](https://en.wikipedia.org/wiki/Caff%C3%A8_macchiato). Schaumfaktoren sind Schätzwerte.

#### Startwerte vom 2026-12-05 (Hintergrund)

Stil-Ratios: Italienisch 1:2.0, Australisch 1:1.3.

Cortado (entschieden 2026-12-05): kleineres Glas statt eigener Füllgrad. Mit 90–120 ml hätte die Formel ca. 1:2.4 Milch ergeben.

Die Quellen widersprechen sich in diesen Punkten:
- **"Italienisch":** Der traditionelle italienische Espresso (INEI: 7 g, 25 ml) liegt eher bei ca. 1:3. 1:2 ist der heutige Specialty-Standard. Der Name ist also ein Label und keine Herkunftsangabe.
- **Ristretto:** Die Angaben reichen von 1:1 bis 1:1.5 (La Marzocco, Five Senses). 1.3 liegt in der Mitte.
- **Flat White:** Er wird mal mit Double Ristretto gemacht, mal mit einem normalen Double (Breville).
- **Cappuccino-Schaum:** INEI rechnet mit 100 ml kalter Milch, die 125 ml aufgeschäumt ergeben (Faktor 1.25). Barista Hustle rechnet mit 50–66 % Lufteinschlag (Faktor 1.5–1.66). 1.35 ist ein Kompromiss.
- **Americano:** Dafür gibt es keinen Standard. Die Angaben reichen von 1:2 bis über 1:4 (Espresso:Wasser), die Quellenlage ist schwach.

Quellen: [La Marzocco – Brew Ratios](https://home.lamarzoccousa.com/brew-ratios-around-world/), [Five Senses – Brew Ratios](https://fivesenses.com.au/blog/brew-ratios-in-espresso), [INEI – Espresso/Cappuccino Italiano Certificato (PDF)](https://www.nespressoguide.com/files/File/istituzionale_inei_hq_en.pdf), [Barista Hustle – Cappuccino](https://baristahustle.com/glossary/cappuccino), [Breville – Flat White/Cappuccino/Latte](https://www.breville.com/en-us/blog/coffee-and-espresso/how-are-flat-whites-cappuccinos-lattes-different), [Coffee Hero – Cortado vs Flat White](https://coffeehero.com.au/blogs/news/cortado-vs-flat-white-size-ratio-taste-compared), [Complete Home Barista – Americano](https://completehomebarista.com/guides/how-to-make-americano/)

### Bohne vs. Packung
- **Bohne** (Produkt, einmal erfasst): Name, Foto, Ristretto-Offset, optionale Details
- **Packung** (jeder Kauf): Röstdatum/MHD, Preis, Gewicht, Kaufdatum, Basis-Mahlgrad + Datum
- **Pro Bohne höchstens eine aktive Packung.** Die Bohnenwahl nutzt implizit die aktive Packung.
- **Nachkauf-Knopf**: nur neues Röstdatum und Preis erfassen; die alte Packung wird automatisch geschlossen, der Mahlgrad übernommen.
- **"Packung leer"**: schliesst die aktive Packung ohne Nachkauf; die Bohne verschwindet aus der Auswahl, bleibt aber in der Datenbank.

### Röstdatum
- Spannweite gross (Specialty < 3 Wochen bis konventionell > 6 Monate).
- Feld: **Röstdatum / MHD / unbekannt**. Röstalter wird angezeigt, später für Hinweise nutzbar.

### Pflichtfelder (minimal)
- Bohne: **Name, Foto**
- Packung: **Datum-Typ (+ Datum ausser bei unbekannt), Mahlgrad**
- Tasse: **Foto, Volumen**
- Optional: Röster, Herkunft, Prozess, Röstgrad, Preis, Gewicht, Notizen, Shop-Link

**Foto ist zentral**; die Auswahl läuft primär über Bilder.

## Datenmodell

(* = Pflicht, PK `id` überall uuid)

- `einstellungen` (genau 1 Zeile): fuellgrad* (default 0.9), milch_rest_ml* (default 15), mahlgrad_schritt* (default 0.25), dosis_single_g* (default 11.5), dosis_doppel_g* (default 17)
- `stil`: id, name* (Italienisch | Australisch), yield_ratio*, offset_aktiv* (bool)
- `bohne`: id, name*, foto_pfad*, ristretto_offset* (numeric 2 Dez., default 1.0), roester, herkunft, prozess, roestgrad, notizen, shop_link, erstellt_am
- `packung`: id, bohne_id*, datum_typ* (roestdatum | mhd | unbekannt), datum, kaufdatum, preis_chf, gewicht_g, mahlgrad* (numeric 2 Dez., Basis), mahlgrad_datum*, aktiv* (bool)
  - Constraint: höchstens 1 aktive Packung pro Bohne (partieller Unique-Index auf bohne_id WHERE aktiv)
  - Constraint: datum ist NULL genau dann, wenn datum_typ = unbekannt
- `tasse`: id, name, foto_pfad*, volumen_ml* (bis Rand)
- `rezept`: id, name*, typ* (pur | milch | wasser), sieb* (single | doppel), schaumfaktor, verhaeltnis, min_fuellung* (default 0.6), schaum_anweisung, sortierung
  - Constraint: schaumfaktor Pflicht genau dann, wenn typ = milch; verhaeltnis Pflicht genau dann, wenn typ = milch oder wasser
- `rezept_tasse` (nur Ausnahmen zur automatischen Zuweisung): rezept_id*, tasse_id*, modus (zulassen | ausblenden | null), standard* (bool); PK (rezept_id, tasse_id); höchstens 1 Standard pro Rezept
- `bezug` (Log): id, zeitpunkt*, packung_id*, rezept_id*, stil_id*, tasse_id, mahlgrad_verwendet* (numeric 2 Dez.), yield_g, zeit_s, geschmack (-3 sehr sauer .. 0 gut .. +3 sehr bitter), notiz (alle freiwillig, null = nicht erfasst)

Fotos: privater Storage-Bucket, Zugriff über signierte URLs, vor dem Upload clientseitig verkleinert.

## Technik

- Frontend: schlanke, mobil-optimierte Web-App / PWA, Hosting z. B. GitHub Pages oder Netlify
- Speicher: **Supabase Free** (500 MB DB, 1 GB Storage; Pause nach 7 Tagen Inaktivität, Resume per Klick im Dashboard)
- Zugriff: Token aus der NFC-URL, vom Client bei jeder Anfrage im Header `x-kaffee-token` mitgeschickt und per RLS geprüft (Tabellen und Storage). Das Token liegt nur als SHA-256-Hash in der DB.
- Schlüssel: Publishable Key (`sb_publishable_...`, löst den Anon-Key ab) im Code; kein Secret Key nötig.
- Fotos: privater Bucket `fotos`, signierte URLs (7 Tage, im Browser zwischengespeichert).
- Plan B bei Limits: PocketBase auf eigenem Raspberry Pi im WLAN
- Verworfen: Firebase (Storage braucht Blaze-Plan), Google Sheet (Fotos umständlich)

## Erweiterungen

**Priorisiert / im Hinterkopf**
- **Shot-Log** ausbauen (Basis seit 2026-12-05 vorhanden, siehe Shot-Log light), z. B. Auswertung oder Hinweise
- **Röstalter-Hinweise**
- **Verbrauchsstatistik:** Tassen/Woche (aus `bezug`) und CHF/Woche (aus Packungspreis und Kaufdatum)

**Ausdrücklich nicht gewünscht**
- Bestandsführung, Brühzeit-Timer, Bluetooth-Waage, NFC-Tags an Tassen, Mahlgrad aus "ähnlichen" Bohnen, Login

## Offene Punkte

1. **Rezept-Kalibrierung im Alltag:** Startwerte stehen (siehe Tabelle), Schaum-Anweisungen fehlen noch.
2. **Tassen erfassen** (in der App): Foto, Volumen bis Rand; die Zuordnung zu Rezepten ergibt sich automatisch.
3. Single-Sieb-Dosis in der Praxis bestätigen (Start 11.5 g, in `einstellungen` änderbar).

## Vorgehen

1. Tassen-Liste vorbereiten; Startwerte im Alltag nachjustieren
2. v1: Rechner + Bohnen-/Packungs-/Tassen-Verwaltung mit Fotos, Nachkauf, Bezug-Log
3. v2: Statistik, Röstalter-Hinweise
4. v3: Shot-Log
