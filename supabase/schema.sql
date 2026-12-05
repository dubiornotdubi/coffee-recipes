-- Kaffee-Rechner: Supabase-Schema (Entwurf v0, 2026-12-05)
-- Noch NICHT ausgefuehrt. Ausfuehren im Supabase SQL Editor, sobald das Projekt existiert.
-- Keine Geheimnisse in dieser Datei: das Token steht nur als SHA-256-Hash in der DB
-- und wird separat gesetzt (siehe ganz unten).

create extension if not exists pgcrypto;

-- ---------- Zugriff ohne Login ----------
-- Der Client schickt das Token aus der NFC-URL bei jeder Anfrage im Header "x-kaffee-token".
-- PostgREST stellt Header als request.headers bereit.
create table app_zugang (
  id int primary key default 1 check (id = 1),
  token_hash text not null
);

create or replace function public.zugang_ok() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from app_zugang
    where token_hash = encode(digest(
      coalesce(current_setting('request.headers', true)::json->>'x-kaffee-token', ''), 'sha256'), 'hex')
  );
$$;

-- ---------- Tabellen ----------
create table einstellungen (
  id int primary key default 1 check (id = 1),
  fuellgrad numeric(3,2) not null default 0.9 check (fuellgrad > 0 and fuellgrad <= 1),
  milch_rest_ml int not null default 15 check (milch_rest_ml >= 0),
  mahlgrad_schritt numeric(3,2) not null default 0.25 check (mahlgrad_schritt > 0),
  dosis_single_g numeric(4,1) not null default 11.5 check (dosis_single_g > 0),
  dosis_doppel_g numeric(4,1) not null default 17 check (dosis_doppel_g > 0)
);

create table stil (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  yield_ratio numeric(3,2) not null check (yield_ratio > 0),
  offset_aktiv boolean not null
);

create table bohne (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  foto_pfad text not null,
  ristretto_offset numeric(4,2) not null default 1.0,
  roester text, herkunft text, prozess text, roestgrad text, notizen text, shop_link text,
  erstellt_am timestamptz not null default now()
);

create table packung (
  id uuid primary key default gen_random_uuid(),
  bohne_id uuid not null references bohne(id) on delete restrict,
  datum_typ text not null check (datum_typ in ('roestdatum','mhd','unbekannt')),
  datum date,
  kaufdatum date default current_date,
  preis_chf numeric(6,2),
  gewicht_g int,
  mahlgrad numeric(5,2) not null,
  mahlgrad_datum date not null default current_date,
  aktiv boolean not null default true,
  check ((datum is null) = (datum_typ = 'unbekannt'))
);
create unique index packung_eine_aktive on packung (bohne_id) where aktiv;

create table tasse (
  id uuid primary key default gen_random_uuid(),
  name text,
  foto_pfad text not null,
  volumen_ml int not null check (volumen_ml > 0)
);

create table rezept (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  typ text not null check (typ in ('pur','milch','wasser')),
  sieb text not null check (sieb in ('single','doppel')),
  schaumfaktor numeric(3,2) check (schaumfaktor is null or schaumfaktor >= 1),
  schaum_anweisung text,
  sortierung int not null default 0,
  check ((schaumfaktor is not null) = (typ = 'milch'))
);

create table rezept_tasse (
  rezept_id uuid not null references rezept(id) on delete cascade,
  tasse_id uuid not null references tasse(id) on delete cascade,
  standard boolean not null default false,
  primary key (rezept_id, tasse_id)
);
create unique index rezept_ein_standard on rezept_tasse (rezept_id) where standard;

create table bezug (
  id uuid primary key default gen_random_uuid(),
  zeitpunkt timestamptz not null default now(),
  packung_id uuid not null references packung(id) on delete restrict,
  rezept_id uuid not null references rezept(id) on delete restrict,
  stil_id uuid not null references stil(id) on delete restrict,
  tasse_id uuid references tasse(id) on delete set null,
  mahlgrad_verwendet numeric(5,2) not null,
  -- freiwillige Details (Shot-Log light); null = nicht erfasst
  yield_g numeric(4,1) check (yield_g is null or yield_g > 0),
  zeit_s int check (zeit_s is null or zeit_s > 0),
  geschmack smallint check (geschmack is null or geschmack between -3 and 3),  -- -3 sehr sauer .. 0 gut .. +3 sehr bitter
  notiz text
);
create index bezug_packung_zeit on bezug (packung_id, zeitpunkt desc);

-- ---------- Nachkauf atomar (alte Packung schliessen, neue mit Mahlgrad anlegen) ----------
create or replace function public.nachkauf(p_bohne uuid, p_datum_typ text, p_datum date, p_preis numeric, p_gewicht int)
returns packung language plpgsql security invoker as $$
declare alt packung; neu packung;
begin
  select * into alt from packung where bohne_id = p_bohne order by aktiv desc, kaufdatum desc nulls last limit 1;
  update packung set aktiv = false where bohne_id = p_bohne and aktiv;
  insert into packung (bohne_id, datum_typ, datum, preis_chf, gewicht_g, mahlgrad, mahlgrad_datum)
  values (p_bohne, p_datum_typ, case when p_datum_typ = 'unbekannt' then null else p_datum end,
          p_preis, coalesce(p_gewicht, alt.gewicht_g), coalesce(alt.mahlgrad, 12), coalesce(alt.mahlgrad_datum, current_date))
  returning * into neu;
  return neu;
end $$;

-- ---------- Row Level Security: alles nur mit gueltigem Token ----------
alter table app_zugang enable row level security;   -- keine Policy: fuer anon unsichtbar
do $$ declare t text; begin
  foreach t in array array['einstellungen','stil','bohne','packung','tasse','rezept','rezept_tasse','bezug'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy token_alles on %I for all to anon using (public.zugang_ok()) with check (public.zugang_ok())', t);
  end loop;
end $$;

-- ---------- Startdaten ----------
insert into einstellungen default values;
insert into stil (name, yield_ratio, offset_aktiv) values ('Italienisch', 2.0, false), ('Australisch', 1.3, true);
insert into rezept (name, typ, sieb, schaumfaktor, schaum_anweisung, sortierung) values
  ('Espresso','pur','single',null,null,1),
  ('Doppio','pur','doppel',null,null,2),
  ('Cortado','milch','doppel',1.05,'Kaum Luft ziehen, nur erwaermen (ca. 60 °C).',3),
  ('Flat White','milch','doppel',1.10,'Kurz Luft ziehen (1-2 s), feiner Mikroschaum, ca. 5 mm.',4),
  ('Cappuccino','milch','doppel',1.35,'Laenger Luft ziehen (3-5 s), Schaum mind. ca. 1 cm.',5),
  ('Americano','wasser','doppel',null,null,6);

-- ---------- Token setzen (einmalig, NICHT ins Repo committen) ----------
-- Im SQL Editor ausfuehren, <TOKEN> durch eine lange Zufallszeichenkette ersetzen:
--   insert into app_zugang (token_hash) values (encode(digest('<TOKEN>', 'sha256'), 'hex'));
-- NFC-URL dann: https://<user>.github.io/<repo>/#k=<TOKEN>

-- OFFEN (naechster Schritt, nicht geprueft):
-- * Fotos: privater Bucket "fotos". Ob Storage-Policies den Header x-kaffee-token sehen,
--   ist nicht verifiziert. Fallback: Upload/Signieren ueber eine kleine Edge Function.
