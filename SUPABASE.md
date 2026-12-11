# Supabase einrichten

Einmalig, dauert ca. 5 Minuten. Es braucht keinen Secret Key: die App nutzt nur den Publishable Key (steht in `index.html`) und das Token aus der NFC-URL.

## 1. Schema ausführen

1. Supabase-Dashboard öffnen, Projekt wählen.
2. Links **SQL Editor** > **New query**.
3. Den ganzen Inhalt von [`supabase/schema.sql`](https://raw.githubusercontent.com/dubiornotdubi/coffee-recipes/main/supabase/schema.sql) einfügen und **Run** klicken.
4. Erwartet: "Success. No rows returned". Falls Supabase vor "destructive operations" warnt: bestätigen (es werden nur neue Tabellen angelegt).

Das legt Tabellen, Zugriffsregeln (RLS), den privaten Foto-Bucket `fotos` und die Rezepte an. Tassen und Bohnen erfasst ihr danach in der App.

## 2. Token erzeugen

Im SQL Editor eine neue Query mit diesem Inhalt ausführen:

```sql
with t as (select encode(extensions.gen_random_bytes(24), 'hex') as token),
     i as (insert into app_zugang (token_hash)
           select encode(extensions.digest(token, 'sha256'), 'hex') from t)
select 'https://dubiornotdubi.github.io/coffee-recipes/#k=' || token as nfc_url from t;
```

Das Ergebnis ist die **NFC-URL**. Sie ist der Schlüssel zu euren Daten:

- Nicht ins Repo, nicht öffentlich teilen.
- In der Datenbank liegt nur ihr Hash; Supabase kann sie später nicht mehr anzeigen. Gut aufbewahren (z. B. Passwort-Manager).
- Die Query nur einmal ausführen. Wer sie ein zweites Mal ausführt, bekommt eine Fehlermeldung (es gibt genau ein Token).

## 3. Handys verbinden

1. NFC-URL auf jedem Handy einmal öffnen. Die App speichert das Token und entfernt es aus der Adresszeile.
2. In der App unter **Mehr > Daten** sollte "Verbunden" stehen.
3. NFC-Tag beschreiben, z. B. mit der App "NFC Tools": Schreiben > Datensatz hinzufügen > URL > NFC-URL einfügen > Schreiben. Ein NTAG213 reicht.

## Token wechseln (falls es in falsche Hände gerät)

```sql
delete from app_zugang;
```

Danach Schritt 2 wiederholen, Tag neu beschreiben und auf jedem Handy unter **Mehr > Daten** "Zugang entfernen" und die neue URL öffnen.

## Update 2026-12-11: feste Rezepte

Wer das Schema vor dem 2026-12-11 eingerichtet hat, führt einmal [`supabase/migration_2026-12-11_feste_rezepte.sql`](https://raw.githubusercontent.com/dubiornotdubi/coffee-recipes/main/supabase/migration_2026-12-11_feste_rezepte.sql) im SQL Editor aus. Sie ergänzt Verhältnis und Mindestfüllung pro Rezept, legt den Espresso Macchiato an und macht aus `rezept_tasse` eine Ausnahmetabelle (alte manuelle Zuordnungen ausser der Standardtasse werden gelöscht). Bis dahin rechnet die App mit den Startwerten, kann aber Tassen-Ausnahmen nicht speichern.

## Hinweise

- Das Gratis-Projekt pausiert nach 7 Tagen ohne Nutzung. Dann zeigt die App "Keine Verbindung"; im Dashboard auf **Restore** klicken.
- Die Demo-Daten aus dem lokalen Modus werden nicht übernommen.
