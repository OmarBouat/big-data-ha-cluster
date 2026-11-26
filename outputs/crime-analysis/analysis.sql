-- LAPD crime analysis, using the existing HDFS CSV.
-- Run setup.sql once to register the external table.
-- All CSV columns are strings; cast numeric fields explicitly.
USE crime_data_db;

-- 1. View a few records (file order, not a random or chronological sample).
SELECT dr_no,date_occ,area_name,crm_cd_desc,CAST(vict_age AS INT) AS victim_age,weapon_desc
FROM crime_data LIMIT 10;

-- 2. Total reports and distinct report identifiers.
SELECT COUNT(*) AS total_records,COUNT(DISTINCT dr_no) AS distinct_report_ids
FROM crime_data;

-- 3. Crimes by police area. These are counts, not population-adjusted rates.
SELECT area_name,COUNT(*) AS crimes
FROM crime_data GROUP BY area_name ORDER BY crimes DESC,area_name;

-- 4. Most common primary crime descriptions.
SELECT crm_cd_desc,COUNT(*) AS crimes
FROM crime_data GROUP BY crm_cd_desc ORDER BY crimes DESC,crm_cd_desc LIMIT 10;

-- 5. Crime trends by occurrence year, rather than report year.
WITH dated AS (
 SELECT CASE WHEN date_occ RLIKE '^[0-9]{2}/[0-9]{2}/[0-9]{4}'
             THEN CAST(SUBSTR(date_occ,7,4) AS INT) ELSE NULL END AS occurrence_year
 FROM crime_data
)
SELECT occurrence_year,COUNT(*) AS crimes
FROM dated GROUP BY occurrence_year ORDER BY occurrence_year;

-- 6. All firearms: codes 101-110 and 115-125 found in this dataset.
-- Excludes starter pistols (111), toy guns (112), simulated guns (113),
-- and air/BB guns (114). Missing weapon values do not mean no weapon was used.
SELECT dr_no,date_occ,area_name,crm_cd_desc,weapon_used_cd,weapon_desc
FROM crime_data WHERE CAST(weapon_used_cd AS INT) IN (101,102,103,104,105,106,107,108,109,110,115,116,117,118,119,120,121,122,123,124,125) LIMIT 20;

SELECT weapon_desc,COUNT(*) AS crimes
FROM crime_data WHERE CAST(weapon_used_cd AS INT) IN (101,102,103,104,105,106,107,108,109,110,115,116,117,118,119,120,121,122,123,124,125)
GROUP BY weapon_desc ORDER BY crimes DESC,weapon_desc;

SELECT COUNT(*) AS firearm_related_reports
FROM crime_data WHERE CAST(weapon_used_cd AS INT) IN (101,102,103,104,105,106,107,108,109,110,115,116,117,118,119,120,121,122,123,124,125);

-- 7. Crime records by recorded victim age, not distinct people.
-- Missing, nonnumeric, zero, and negative ages are unknown/invalid.
WITH ages AS (
 SELECT CAST(vict_age AS INT) AS age FROM crime_data
), grouped AS (
 SELECT CASE WHEN age IS NULL OR age<=0 THEN 'Unknown / invalid'
   WHEN age<18 THEN 'Under 18'
   WHEN age<25 THEN '18-24'
   WHEN age<35 THEN '25-34'
   WHEN age<45 THEN '35-44'
   WHEN age<55 THEN '45-54'
   WHEN age<65 THEN '55-64'
   ELSE '65+' END AS age_group
 FROM ages
)
SELECT age_group,COUNT(*) AS crimes
FROM grouped GROUP BY age_group ORDER BY crimes DESC,age_group;
