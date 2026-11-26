-- One CSV scan computes all requested summary distributions.
SELECT metric, bucket, COUNT(*) AS records
FROM crime_data_db.crime_data
LATERAL VIEW stack(6,
  'total', 'All records',
  'area', CASE WHEN TRIM(area_name)='' OR area_name IS NULL THEN 'Unknown' ELSE TRIM(area_name) END,
  'description', CASE WHEN TRIM(crm_cd_desc)='' OR crm_cd_desc IS NULL THEN 'Unknown' ELSE TRIM(crm_cd_desc) END,
  'year', CASE WHEN date_occ RLIKE '^[0-9]{2}/[0-9]{2}/[0-9]{4}' THEN SUBSTR(date_occ,7,4) ELSE 'Unknown' END,
  'age_group', CASE
    WHEN CAST(vict_age AS INT) IS NULL OR CAST(vict_age AS INT)<=0 THEN 'Unknown / invalid'
    WHEN CAST(vict_age AS INT)<18 THEN 'Under 18'
    WHEN CAST(vict_age AS INT)<25 THEN '18-24'
    WHEN CAST(vict_age AS INT)<35 THEN '25-34'
    WHEN CAST(vict_age AS INT)<45 THEN '35-44'
    WHEN CAST(vict_age AS INT)<55 THEN '45-54'
    WHEN CAST(vict_age AS INT)<65 THEN '55-64'
    ELSE '65+' END,
  'firearm', CASE WHEN CAST(weapon_used_cd AS INT) IN (101,102,103,104,105,106,107,108,109,110,115,116,117,118,119,120,121,122,123,124,125) THEN TRIM(weapon_desc) ELSE NULL END
) metrics AS metric, bucket
WHERE bucket IS NOT NULL
GROUP BY metric,bucket
ORDER BY metric ASC, records DESC, bucket ASC;
