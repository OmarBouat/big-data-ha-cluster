# Crime database analysis

Analyzed `1,004,894` crime report records in `crime_data_db.crime_data` using Hive over the existing HDFS CSV. The complete Hive summary was independently cross-checked against the source CSV; all distributions matched.

## 1. View a few records

First five records returned by Hive; file order, not a random or chronological sample.

| Report ID | Occurrence date | Area | Primary crime description | Victim age | Weapon |
| --- | --- | --- | --- | --- | --- |
| 211507896 | 11/07/2020 | N Hollywood | THEFT OF IDENTITY | 31 | Not recorded |
| 201516622 | 10/18/2020 | N Hollywood | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | 32 | KNIFE WITH BLADE 6INCHES OR LESS |
| 240913563 | 10/30/2020 | Van Nuys | THEFT OF IDENTITY | 30 | Not recorded |
| 210704711 | 12/24/2020 | Wilshire | THEFT FROM MOTOR VEHICLE - GRAND ($950.01 AND OVER) | 47 | Not recorded |
| 201418201 | 09/29/2020 | Pacific | THEFT FROM MOTOR VEHICLE - PETTY ($950 & UNDER) | 63 | Not recorded |

## 2. Total crimes reported

- Total records: **1,004,894**.
- Distinct report IDs in the CSV cross-check: **1,004,894**; duplicate or missing report IDs: **0**.
Each row is treated as one report. Additional crime-code columns are not counted as separate reports.

## 3. Crimes by police area

| Area | Reports | Share of all reports |
| --- | --- | --- |
| Central | 69,668 | 6.93% |
| 77th Street | 61,756 | 6.15% |
| Pacific | 59,513 | 5.92% |
| Southwest | 57,434 | 5.72% |
| Hollywood | 52,429 | 5.22% |
| N Hollywood | 51,106 | 5.09% |
| Olympic | 50,070 | 4.98% |
| Southeast | 49,929 | 4.97% |
| Newton | 49,173 | 4.89% |
| Wilshire | 48,237 | 4.80% |
| Rampart | 46,824 | 4.66% |
| West LA | 45,725 | 4.55% |
| Northeast | 42,951 | 4.27% |
| Van Nuys | 42,881 | 4.27% |
| West Valley | 42,146 | 4.19% |
| Devonshire | 41,743 | 4.15% |
| Harbor | 41,392 | 4.12% |
| Topanga | 41,365 | 4.12% |
| Mission | 40,342 | 4.01% |
| Hollenbeck | 37,081 | 3.69% |
| Foothill | 33,129 | 3.30% |

Central has the largest number of reports in this file. These counts do not measure population-adjusted crime risk.

## 4. Most common primary crime descriptions

| Description | Reports | Share of all reports |
| --- | --- | --- |
| VEHICLE - STOLEN | 115,184 | 11.46% |
| BATTERY - SIMPLE ASSAULT | 74,821 | 7.45% |
| BURGLARY FROM VEHICLE | 63,515 | 6.32% |
| THEFT OF IDENTITY | 62,536 | 6.22% |
| VANDALISM - FELONY ($400 & OVER, ALL CHURCH VANDALISMS) | 61,086 | 6.08% |
| BURGLARY | 57,871 | 5.76% |
| THEFT PLAIN - PETTY ($950 & UNDER) | 53,716 | 5.35% |
| ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | 53,523 | 5.33% |
| INTIMATE PARTNER - SIMPLE ASSAULT | 46,712 | 4.65% |
| THEFT FROM MOTOR VEHICLE - PETTY ($950 & UNDER) | 41,311 | 4.11% |

Descriptions use `crm_cd_desc`, the primary crime description.

## 5. Crime trends by occurrence year

| Occurrence year | Reports | Change from previous year |
| --- | --- | --- |
| 2020 | 199,847 | — |
| 2021 | 209,876 | +5.02% |
| 2022 | 235,259 | +12.09% |
| 2023 | 232,345 | -1.24% |
| 2024 | 127,567 | -45.10% |

2022 has the highest count in this snapshot. The lower 2024 count alone does not establish an equivalent reduction in crime: reporting coverage and reporting delays affect the dataset.
Occurrence dates extend to 2024-12-30; report dates extend to 2025-03-28. Yearly figures use occurrence dates, not report dates.

## 6. Filter: all firearms

**37,326 reports (3.71% of all reports)** have a recorded weapon code classified here as a firearm.

Included codes: 101–110 and 115–125, covering the firearm descriptions present in this file. Excluded codes: 111 (starter pistol/revolver), 112 (toy gun), 113 (simulated gun), and 114 (air/BB gun). Stun guns are not included.

| Recorded firearm description | Reports | Share of all reports |
| --- | --- | --- |
| HAND GUN | 20,182 | 2.01% |
| SEMI-AUTOMATIC PISTOL | 7,267 | 0.72% |
| UNKNOWN FIREARM | 6,582 | 0.65% |
| REVOLVER | 1,186 | 0.12% |
| OTHER FIREARM | 948 | 0.09% |
| RIFLE | 496 | 0.05% |
| SHOTGUN | 315 | 0.03% |
| HECKLER & KOCH 93 SEMIAUTOMATIC ASSAULT RIFLE | 104 | 0.01% |
| ASSAULT WEAPON/UZI/AK47/ETC | 77 | 0.01% |
| SEMI-AUTOMATIC RIFLE | 55 | 0.01% |
| SAWED OFF RIFLE/SHOTGUN | 29 | 0.00% |
| AUTOMATIC WEAPON/SUB-MACHINE GUN | 28 | 0.00% |
| UNK TYPE SEMIAUTOMATIC ASSAULT RIFLE | 15 | 0.00% |
| RELIC FIREARM | 13 | 0.00% |
| UZI SEMIAUTOMATIC ASSAULT RIFLE | 10 | 0.00% |
| ANTIQUE FIREARM | 9 | 0.00% |
| MAC-11 SEMIAUTOMATIC ASSAULT WEAPON | 3 | 0.00% |
| HECKLER & KOCH 91 SEMIAUTOMATIC ASSAULT RIFLE | 2 | 0.00% |
| M-14 SEMIAUTOMATIC ASSAULT RIFLE | 2 | 0.00% |
| MAC-10 SEMIAUTOMATIC ASSAULT WEAPON | 2 | 0.00% |
| M1-1 SEMIAUTOMATIC ASSAULT RIFLE | 1 | 0.00% |

Weapon code is missing in 677,678 reports (67.44%). Missing weapon information does not establish that no weapon was used.

Example matching records:

| Report ID | Occurrence date | Area | Primary crime | Weapon |
| --- | --- | --- | --- | --- |
| 201911106 | 04/26/2020 | Mission | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | HAND GUN |
| 201819475 | 10/24/2020 | Southeast | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | UNKNOWN FIREARM |
| 201812631 | 06/16/2020 | Southeast | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | HAND GUN |
| 201400766 | 06/21/2020 | Pacific | VANDALISM - FELONY ($400 & OVER, ALL CHURCH VANDALISMS) | SEMI-AUTOMATIC PISTOL |
| 201311277 | 05/23/2020 | Newton | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | HAND GUN |
| 201614562 | 11/07/2020 | Foothill | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | HAND GUN |
| 201800674 | 04/22/2020 | Southeast | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | SEMI-AUTOMATIC PISTOL |
| 202014852 | 09/19/2020 | Olympic | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | HAND GUN |
| 201811304 | 05/18/2020 | Southeast | BRANDISH WEAPON | SEMI-AUTOMATIC PISTOL |
| 201318104 | 10/07/2020 | Newton | ASSAULT WITH DEADLY WEAPON, AGGRAVATED ASSAULT | RIFLE |

## 7. Victim age groups

| Recorded victim age | Reports | Share of all reports |
| --- | --- | --- |
| Under 18 | 25,566 | 2.54% |
| 18-24 | 94,949 | 9.45% |
| 25-34 | 205,218 | 20.42% |
| 35-44 | 162,141 | 16.14% |
| 45-54 | 112,736 | 11.22% |
| 55-64 | 79,458 | 7.91% |
| 65+ | 55,511 | 5.52% |
| Unknown / invalid | 269,315 | 26.80% |

Zero, negative, missing, or nonnumeric ages are grouped as unknown/invalid: **269,315 reports (26.80%)**. Among records with positive ages, 25–34 is the largest group. These counts describe crime records, not distinct victims. Positive ages are retained as recorded, including the source value 120.

## Reproduce

`setup.sql` registers the external table without deleting source data. CSV columns are strings so numeric fields are cast explicitly in the analysis.
`analysis.sql` contains the seven readable query groups. `aggregate.sql` is the single-scan summary query used for this run. `results.json` contains full results and samples.

Source dataset: [LAPD Crime Data from 2020 to 2024](https://data.lacity.org/w/2nrs-mtv8/ir6t-6fx6). Computed results above use the local snapshot already present in HDFS.
