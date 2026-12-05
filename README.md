# Kaffee-Rechner

Private Web-App für die Kaffeemaschine zu Hause (Bezzera BZ10, Mühle G-iota DF54). Aufruf über einen NFC-Tag an der Maschine. Nach Auswahl von Bohne, Getränk, Stil und Tasse zeigt sie Mahlgrad, Dosis, Ziel-Yield und die Menge Milch bzw. Wasser an.

## Stand

Prototyp. Zwei Modi:

- **Verbunden** (mit Token aus der NFC-URL): gemeinsame Daten und Fotos in Supabase. Einrichtung: [SUPABASE.md](SUPABASE.md).
- **Demo** (ohne Token): Beispieldaten nur im Browser des Geräts (localStorage).

## Dateien

- `index.html`: die ganze App, eine statische Datei ohne Build-Schritt (GitHub Pages)
- `supabase/schema.sql`: Datenbankschema mit Zugriff per Token (RLS), Foto-Bucket und Rezepten
- `SUPABASE.md`: Einrichtung Schritt für Schritt
- `docs/KONZEPT.md`: Konzept mit allen Entscheidungen, Datenmodell und Rezept-Startwerten

## Zugriff und Geheimnisse

Das Repo ist öffentlich. Es enthält keine Geheimnisse und soll auch keine enthalten:

- Das Zugriffstoken steht nur in der NFC-URL (`#k=...`) und im localStorage des Handys, in der Datenbank nur als SHA-256-Hash.
- Im Code stehen nur die Supabase-URL und der Publishable Key, beide zum Veröffentlichen gedacht. Ohne gültiges Token liefert die Datenbank nichts (RLS prüft den Header `x-kaffee-token`).

## Lokal ansehen

`index.html` im Browser öffnen.
