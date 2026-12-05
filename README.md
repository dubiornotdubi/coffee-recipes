# Kaffee-Rechner

Private Web-App für die Kaffeemaschine zu Hause (Bezzera BZ10, Mühle G-iota DF54). Aufruf über einen NFC-Tag an der Maschine. Nach Auswahl von Bohne, Getränk, Stil und Tasse zeigt sie Mahlgrad, Dosis, Ziel-Yield und die Menge Milch bzw. Wasser an.

## Stand

Prototyp v0. Die Daten liegen nur im Browser des jeweiligen Geräts (localStorage) und starten mit Beispieldaten. Die Anbindung an Supabase ist der nächste Schritt.

## Dateien

- `index.html`: die ganze App, eine statische Datei ohne Build-Schritt (GitHub Pages)
- `supabase/schema.sql`: Entwurf des Datenbankschemas mit Zugriff per Token (RLS); noch nicht auf Supabase ausgeführt
- `docs/KONZEPT.md`: Konzept mit allen Entscheidungen, Datenmodell und Rezept-Startwerten

## Zugriff und Geheimnisse

Das Repo ist öffentlich. Es enthält keine Geheimnisse und soll auch keine enthalten:

- Das Zugriffstoken steht nur in der NFC-URL (`#k=...`) und im localStorage des Handys, in der Datenbank nur als SHA-256-Hash.
- Im Code steht später höchstens die öffentliche Supabase-URL und der Anon-Key. Ohne gültiges Token liefert die Datenbank nichts.

## Lokal ansehen

`index.html` im Browser öffnen.
