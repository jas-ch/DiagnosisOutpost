# Outbreak Data Sources — Current Quick Reference

Implementation reviewed 2027-01-01. This page lists the current registry, regions, and aggregate behavior. For the historical 2026-10-20 freshness check, additional researched sources, and detailed selection semantics, see `docs/outbreak_data_sources.md`.

## Three distinct condition sets

- **12 Outbreak Intel YAML diseases:** Influenza A, COVID-19, Measles, Norovirus, Mpox, Dengue fever, Pertussis, Respiratory Syncytial Virus (RSV), Scarlet fever, Hand-foot-mouth disease, Chickenpox, and Acute Respiratory Infection (ARI).
- **12 RiskEngine conditions:** the same list except **Common Cold replaces ARI**. Risk scoring is separate from outbreak aggregation and receives neither location nor public outbreak snapshots.
- **Seven conditions with dedicated non-US/global aggregation:** Influenza A, COVID-19, Measles, Mpox, Dengue fever, RSV, and ARI. Other diseases can have snapshots or WHO alert records without a dedicated global numeric aggregate.

## Registered fetchers and upstream sources

| Registry key | Coverage | Upstream source | Normalized output |
|---|---|---|---|
| `cdc_nndss` | US | [CDC NNDSS weekly data](https://data.cdc.gov/resource/x9gk-5huc.json) | Recognized conditions; current-week `weekly_count` and cumulative-YTD case counts. |
| `cdc_resp_naat` | US | [CDC Respiratory NAAT](https://data.cdc.gov/resource/rgnm-fkqb.json) | Pathogen percent positivity. |
| `cdc_nssp_ed_resp` | US | [CDC NSSP ED Resp](https://data.cdc.gov/resource/vjzj-u7u8.json) | Pathogen percentage of emergency-department visits. |
| `cdc_wastewater` | US state/county/site | [CDC NWSS Wastewater](https://data.cdc.gov/resource/atcp-73re.json) | Pathogen wastewater levels and categories. |
| `cdc_ari_activity` | US states | [CDC ARI Activity Levels](https://data.cdc.gov/resource/f3zz-zga5.json) | ARI activity-category text, not case counts. |
| `cdc_hosp_resp` | US | [CDC Hospital Respiratory Data](https://data.cdc.gov/resource/vdzy-6i9v.json) | Weekly new COVID-19, Influenza A, and RSV admissions. |
| `cdc_mpox` | US state/county/site | [CDC Mpox Wastewater](https://data.cdc.gov/resource/xpxn-rzgz.json) | Mpox PCR target concentrations, not clinical case counts. |
| `cdc_dengue` | US | [CDC NNDSS](https://data.cdc.gov/resource/x9gk-5huc.json), filtered for dengue | Weekly and cumulative-YTD dengue cases. |
| `cdc_measles` | US | [CDC NNDSS](https://data.cdc.gov/resource/x9gk-5huc.json), filtered for measles | Weekly and cumulative-YTD measles cases. |
| `who_covid` | Global countries | [WHO COVID-19 global CSV](https://srhdpeuwpubsa.blob.core.windows.net/whdh/COVID/WHO-COVID-19-global-data.csv) | New cases and deaths; stored under source name `who_covid_cases`. |
| `who_don` | Global/event countries | [WHO Disease Outbreak News](https://www.who.int/api/emergencies/diseaseoutbreaknews) | Keyword-matched outbreak alerts, not cumulative case counts. |
| `who_flunet` | Global countries | [WHO FluNet](https://xmart-api-public.who.int/FLUMART/VIW_FNT?&$format=csv) | Recent Influenza A and RSV specimen counts plus ARI/ILI activity. |
| `who_measles_monthly` | Global countries | [WHO provisional measles/rubella Excel](https://immunizationdata.who.int/docs/librariesprovider21/measles-and-rubella/404-table-web-epi-curve-data.xlsx) | Recent monthly measles totals. |
| `who_mpox` | Global countries | [WHO xMART validated Mpox](https://xmart-api-public.who.int/MPX/V_MPX_VALIDATED_DAILY) | Recent daily new and total confirmed cases. |
| `paho_dengue` | Americas | [PAHO Dengue Indicators](https://opendata.paho.org/en/dengue-indicators) and two legacy indicator pages | Registered dashboard/HTML probe; the current implementation emits no snapshots. |
| `ecdc_respiratory` | European countries | [ECDC sentinel respiratory CSV](https://raw.githubusercontent.com/EU-ECDC/Respiratory_viruses_weekly_data/main/data/sentinelTestsDetectionsPositivity.csv) | Weekly pathogen indicators; fallback coverage for Influenza A and RSV. |

## Aggregate and API quick reference

- `POST /admin/ingest?source=<key>` accepts one key or a comma-separated selection. Its internal per-source fetch cap defaults to 5000; the route does **not** accept a `limit` query parameter.
- `GET /outbreaks/recent` defaults to 90 days and 1000 rows. `minimal=true` reduces response fields without changing row selection.
- `GET /outbreaks/aggregate` serves `AggregateCache`, refreshed after ingestion, or computes from the last 365 days when the cache is empty.
- Canonical-name aliases merge labels such as RSV, SARS-CoV-2, ARI, and varicella. The Flutter carousel also creates dynamic cards for snapshot conditions absent from the YAML.
- Aggregate blocks expose `weekly_new`, `ytd`, `weekly_change`, source/report-date metadata, and `is_admissions`. Admissions are labelled as admissions. US percentage, activity, and wastewater metrics and WHO alert records return null case-style fields; the ECDC fallback instead sums source-specific indicator rows. WHO monthly measles totals use these shared field names even though the selected period is monthly.
- WHO COVID-19, FluNet, measles, and Mpox sources already include US rows and are not combined with a second US total. PAHO is Americas-only and currently empty, so dengue can fall back to US data; ECDC is European fallback coverage. The Global toggle therefore does not guarantee worldwide numeric coverage for every condition.
- FluNet chooses the best-reported of the latest four weeks. WHO measles chooses a sufficiently reported recent month. COVID-19 and Mpox avoid sparse latest dates using recent-total thresholds. Exact rules are documented in `docs/outbreak_data_sources.md`.
