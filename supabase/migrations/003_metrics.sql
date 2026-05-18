-- 003_metrics.sql
-- Metrics catalog. Keys are stable, human-readable strings used as foreign
-- keys from economic_data_points. `source_priority` controls which source's
-- value wins on conflicts (e.g. ['eurostat','oecd','imf']).

create table if not exists public.metrics (
  key text primary key,
  display_name text not null,
  unit text not null,
  category text not null check (category in (
    'fiscal_spending',
    'fiscal_revenue',
    'fiscal_balance',
    'macro',
    'monetary',
    'structural'
  )),
  frequency text not null check (frequency in ('annual', 'quarterly', 'monthly', 'weekly', 'daily')),
  source_priority text[] not null default array[]::text[],
  description text,
  methodology_url text,
  display_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists metrics_category_idx on public.metrics (category);
create index if not exists metrics_frequency_idx on public.metrics (frequency);

alter table public.metrics enable row level security;

drop policy if exists metrics_public_read on public.metrics;
create policy metrics_public_read on public.metrics
  for select using (is_active = true);

-- Seed the metrics that Session 2 will populate.
insert into public.metrics (key, display_name, unit, category, frequency, source_priority, description, display_order)
values
  -- Fiscal
  ('gov_expenditure_total_pct_gdp',         'Government expenditure (% GDP)',     '% of GDP', 'fiscal_spending', 'annual', array['eurostat'], 'Total general government expenditure as a share of GDP.', 10),
  ('gov_revenue_total_pct_gdp',             'Government revenue (% GDP)',         '% of GDP', 'fiscal_revenue',  'annual', array['eurostat'], 'Total general government revenue as a share of GDP.',     20),
  ('gov_deficit_pct_gdp',                   'Budget deficit/surplus (% GDP)',     '% of GDP', 'fiscal_balance',  'annual', array['eurostat'], 'General government net lending/borrowing.',               30),
  ('gov_debt_pct_gdp',                      'Government debt (% GDP)',            '% of GDP', 'fiscal_balance',  'annual', array['eurostat'], 'General government consolidated gross debt.',             40),
  ('gov_debt_eur_millions',                 'Government debt (€m)',               'EUR mn',   'fiscal_balance',  'annual', array['eurostat'], 'Absolute consolidated gross debt in euros.',              50),
  ('gov_expenditure_health_pct_gdp',        'Health spending (% GDP)',            '% of GDP', 'fiscal_spending', 'annual', array['eurostat'], 'COFOG 07 — Health.',                                      60),
  ('gov_expenditure_education_pct_gdp',     'Education spending (% GDP)',         '% of GDP', 'fiscal_spending', 'annual', array['eurostat'], 'COFOG 09 — Education.',                                   70),
  ('gov_expenditure_defence_pct_gdp',       'Defence spending (% GDP)',           '% of GDP', 'fiscal_spending', 'annual', array['eurostat'], 'COFOG 02 — Defence.',                                     80),
  ('gov_expenditure_social_protection_pct_gdp', 'Social protection spending (% GDP)', '% of GDP', 'fiscal_spending', 'annual', array['eurostat'], 'COFOG 10 — Social protection.',                       90),
  -- Macro
  ('gdp_nominal_eur_millions',              'GDP nominal (€m)',                   'EUR mn',   'macro',           'annual', array['eurostat'], 'GDP at current market prices.',                          100),
  ('gdp_real_growth_pct',                   'GDP real growth (%)',                '%',        'macro',           'annual', array['eurostat'], 'Real GDP growth, chained volumes.',                       110),
  ('gdp_per_capita_eur',                    'GDP per capita (€)',                 'EUR',      'macro',           'annual', array['eurostat'], 'Nominal GDP per capita.',                                 120),
  ('hicp_annual_pct',                       'Inflation HICP (%)',                 '%',        'macro',           'annual', array['eurostat'], 'Harmonised Index of Consumer Prices, annual rate.',       130),
  ('unemployment_rate_pct',                 'Unemployment rate (%)',              '%',        'macro',           'annual', array['eurostat'], 'Annual unemployment rate, 15-74.',                        140),
  ('population_total',                      'Population',                         'persons',  'structural',      'annual', array['eurostat'], 'Population on 1 January.',                                150),
  -- Monetary (filled in Session 3)
  ('ecb_main_refi_rate',                    'ECB main refi rate (%)',             '%',        'monetary',        'daily',  array['ecb'],      'ECB main refinancing operations rate.',                  200),
  ('ecb_deposit_facility_rate',             'ECB deposit facility rate (%)',      '%',        'monetary',        'daily',  array['ecb'],      'ECB deposit facility rate.',                              210),
  ('ecb_marginal_lending_rate',             'ECB marginal lending rate (%)',      '%',        'monetary',        'daily',  array['ecb'],      'ECB marginal lending facility rate.',                     220),
  ('ecb_balance_sheet_total',               'ECB balance sheet total',            'EUR mn',   'monetary',        'weekly', array['ecb'],      'Total assets of the Eurosystem balance sheet.',           230),
  ('m1_eurozone',                           'M1 money supply',                    'EUR mn',   'monetary',        'monthly',array['ecb'],      'M1 monetary aggregate, eurozone.',                        240),
  ('m2_eurozone',                           'M2 money supply',                    'EUR mn',   'monetary',        'monthly',array['ecb'],      'M2 monetary aggregate, eurozone.',                        250),
  ('m3_eurozone',                           'M3 money supply',                    'EUR mn',   'monetary',        'monthly',array['ecb'],      'M3 monetary aggregate, eurozone.',                        260),
  ('eur_usd_rate',                          'EUR/USD',                            'rate',     'monetary',        'daily',  array['ecb'],      'EUR/USD reference exchange rate.',                        270),
  ('eur_gbp_rate',                          'EUR/GBP',                            'rate',     'monetary',        'daily',  array['ecb'],      'EUR/GBP reference exchange rate.',                        280),
  ('eurozone_hicp_headline',                'Eurozone HICP headline (%)',         '%',        'monetary',        'monthly',array['ecb'],      'Eurozone headline HICP, annual rate.',                    290),
  ('eurozone_hicp_core',                    'Eurozone HICP core (%)',             '%',        'monetary',        'monthly',array['ecb'],      'Eurozone core HICP (excl. energy and food).',             300),
  ('bund_10y_yield',                        '10-year Bund yield (%)',             '%',        'monetary',        'daily',  array['ecb'],      'German 10-year government bond yield.',                   310)
on conflict (key) do nothing;
