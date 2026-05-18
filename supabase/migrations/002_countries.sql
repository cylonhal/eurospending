-- 002_countries.sql
-- Countries table + seed.
-- Uses ISO 3166-1 alpha-2 codes as the primary key for compactness and
-- compatibility with Eurostat/ECB country lists. Aggregates (EZ19, EU27) use
-- pseudo codes that match Eurostat conventions (EA19, EU27_2020) for
-- straightforward joins later.

create table if not exists public.countries (
  iso_code text primary key,
  name text not null,
  slug text not null unique,
  flag_emoji text,
  joined_eurozone date,
  joined_eu date,
  capital text,
  population_baseline bigint,
  is_aggregate boolean not null default false,
  is_eu_member boolean not null default true,
  display_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists countries_display_order_idx on public.countries (display_order);

alter table public.countries enable row level security;

drop policy if exists countries_public_read on public.countries;
create policy countries_public_read on public.countries
  for select using (true);

-- Seed: EU27 members
insert into public.countries (iso_code, name, slug, flag_emoji, joined_eurozone, joined_eu, capital, is_aggregate, is_eu_member, display_order)
values
  ('AT', 'Austria',        'austria',        '🇦🇹', '1999-01-01', '1995-01-01', 'Vienna',     false, true,  10),
  ('BE', 'Belgium',        'belgium',        '🇧🇪', '1999-01-01', '1958-01-01', 'Brussels',   false, true,  20),
  ('BG', 'Bulgaria',       'bulgaria',       '🇧🇬', null,         '2007-01-01', 'Sofia',      false, true,  30),
  ('HR', 'Croatia',        'croatia',        '🇭🇷', '2023-01-01', '2013-07-01', 'Zagreb',     false, true,  40),
  ('CY', 'Cyprus',         'cyprus',         '🇨🇾', '2008-01-01', '2004-05-01', 'Nicosia',    false, true,  50),
  ('CZ', 'Czechia',        'czechia',        '🇨🇿', null,         '2004-05-01', 'Prague',     false, true,  60),
  ('DK', 'Denmark',        'denmark',        '🇩🇰', null,         '1973-01-01', 'Copenhagen', false, true,  70),
  ('EE', 'Estonia',        'estonia',        '🇪🇪', '2011-01-01', '2004-05-01', 'Tallinn',    false, true,  80),
  ('FI', 'Finland',        'finland',        '🇫🇮', '1999-01-01', '1995-01-01', 'Helsinki',   false, true,  90),
  ('FR', 'France',         'france',         '🇫🇷', '1999-01-01', '1958-01-01', 'Paris',      false, true, 100),
  ('DE', 'Germany',        'germany',        '🇩🇪', '1999-01-01', '1958-01-01', 'Berlin',     false, true, 110),
  ('GR', 'Greece',         'greece',         '🇬🇷', '2001-01-01', '1981-01-01', 'Athens',     false, true, 120),
  ('HU', 'Hungary',        'hungary',        '🇭🇺', null,         '2004-05-01', 'Budapest',   false, true, 130),
  ('IE', 'Ireland',        'ireland',        '🇮🇪', '1999-01-01', '1973-01-01', 'Dublin',     false, true, 140),
  ('IT', 'Italy',          'italy',          '🇮🇹', '1999-01-01', '1958-01-01', 'Rome',       false, true, 150),
  ('LV', 'Latvia',         'latvia',         '🇱🇻', '2014-01-01', '2004-05-01', 'Riga',       false, true, 160),
  ('LT', 'Lithuania',      'lithuania',      '🇱🇹', '2015-01-01', '2004-05-01', 'Vilnius',    false, true, 170),
  ('LU', 'Luxembourg',     'luxembourg',     '🇱🇺', '1999-01-01', '1958-01-01', 'Luxembourg', false, true, 180),
  ('MT', 'Malta',          'malta',          '🇲🇹', '2008-01-01', '2004-05-01', 'Valletta',   false, true, 190),
  ('NL', 'Netherlands',    'netherlands',    '🇳🇱', '1999-01-01', '1958-01-01', 'Amsterdam',  false, true, 200),
  ('PL', 'Poland',         'poland',         '🇵🇱', null,         '2004-05-01', 'Warsaw',     false, true, 210),
  ('PT', 'Portugal',       'portugal',       '🇵🇹', '1999-01-01', '1986-01-01', 'Lisbon',     false, true, 220),
  ('RO', 'Romania',        'romania',        '🇷🇴', null,         '2007-01-01', 'Bucharest',  false, true, 230),
  ('SK', 'Slovakia',       'slovakia',       '🇸🇰', '2009-01-01', '2004-05-01', 'Bratislava', false, true, 240),
  ('SI', 'Slovenia',       'slovenia',       '🇸🇮', '2007-01-01', '2004-05-01', 'Ljubljana',  false, true, 250),
  ('ES', 'Spain',          'spain',          '🇪🇸', '1999-01-01', '1986-01-01', 'Madrid',     false, true, 260),
  ('SE', 'Sweden',         'sweden',         '🇸🇪', null,         '1995-01-01', 'Stockholm',  false, true, 270)
on conflict (iso_code) do nothing;

-- Aggregates (use Eurostat-style codes)
insert into public.countries (iso_code, name, slug, flag_emoji, is_aggregate, is_eu_member, display_order)
values
  ('EA19',     'Eurozone (EA19)',      'eurozone',     '🇪🇺', true, false, 1),
  ('EA20',     'Eurozone (EA20)',      'eurozone-ea20','🇪🇺', true, false, 2),
  ('EU27_2020','European Union (EU27)','european-union','🇪🇺', true, false, 3)
on conflict (iso_code) do nothing;

-- Comparison countries (non-EU)
insert into public.countries (iso_code, name, slug, flag_emoji, joined_eu, capital, is_aggregate, is_eu_member, display_order)
values
  ('GB', 'United Kingdom', 'united-kingdom', '🇬🇧', null, 'London',  false, false, 500),
  ('US', 'United States',  'united-states',  '🇺🇸', null, 'Washington D.C.', false, false, 510),
  ('CH', 'Switzerland',    'switzerland',    '🇨🇭', null, 'Bern',    false, false, 520),
  ('NO', 'Norway',         'norway',         '🇳🇴', null, 'Oslo',    false, false, 530)
on conflict (iso_code) do nothing;
