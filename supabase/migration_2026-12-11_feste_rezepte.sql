-- Migration fuer ein bestehendes Supabase-Projekt (Schema vom 2026-12-05).
-- Feste Rezepte mit Verhaeltnissen, Espresso Macchiato, rezept_tasse wird Ausnahmetabelle.
-- Einmal komplett im SQL Editor ausfuehren. Neue Projekte brauchen das nicht (schema.sql enthaelt es).
begin;

alter table rezept
  add column verhaeltnis numeric(3,1) check (verhaeltnis is null or verhaeltnis > 0),
  add column min_fuellung numeric(3,2) not null default 0.6 check (min_fuellung between 0 and 1);

update rezept set verhaeltnis = null, min_fuellung = 0.25, sortierung = 1 where name = 'Espresso';
update rezept set verhaeltnis = null, min_fuellung = 0.25, sortierung = 3 where name = 'Doppio';
update rezept set verhaeltnis = 1.0, sortierung = 4 where name = 'Cortado';
update rezept set verhaeltnis = 3.0, sortierung = 5 where name = 'Flat White';
update rezept set verhaeltnis = 2.5, sortierung = 6 where name = 'Cappuccino';
update rezept set verhaeltnis = 4.0, sortierung = 7 where name = 'Americano';
-- selbst angelegte Rezepte ohne Wert bekommen 1:1
update rezept set verhaeltnis = 1.0 where verhaeltnis is null and typ in ('milch','wasser');

insert into rezept (name, typ, sieb, schaumfaktor, verhaeltnis, min_fuellung, schaum_anweisung, sortierung)
values ('Espresso Macchiato','milch','single',1.50,0.4,0.30,'Nur Schaum: kleine Menge aufschäumen, 1-2 Löffel Schaum auf den Espresso.',2)
on conflict (name) do nothing;

alter table rezept add check ((verhaeltnis is not null) = (typ in ('milch','wasser')));

-- Alte manuelle Zuordnungen entfallen; nur die Standardtasse bleibt als Wunsch.
alter table rezept_tasse add column modus text check (modus is null or modus in ('zulassen','ausblenden'));
delete from rezept_tasse where not standard;

commit;
