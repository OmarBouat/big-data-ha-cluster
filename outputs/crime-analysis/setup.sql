-- Register the existing HDFS CSV. No source data is moved or deleted.
CREATE DATABASE IF NOT EXISTS crime_data_db;
CREATE EXTERNAL TABLE IF NOT EXISTS crime_data_db.crime_data (
  dr_no STRING,
  date_rptd STRING,
  date_occ STRING,
  time_occ STRING,
  area STRING,
  area_name STRING,
  rpt_dist_no STRING,
  part_1_2 STRING,
  crm_cd STRING,
  crm_cd_desc STRING,
  mocodes STRING,
  vict_age STRING,
  vict_sex STRING,
  vict_descent STRING,
  premis_cd STRING,
  premis_desc STRING,
  weapon_used_cd STRING,
  weapon_desc STRING,
  status STRING,
  status_desc STRING,
  crm_cd_1 STRING,
  crm_cd_2 STRING,
  crm_cd_3 STRING,
  crm_cd_4 STRING,
  location STRING,
  cross_street STRING,
  lat STRING,
  lon STRING
)
ROW FORMAT SERDE 'org.apache.hadoop.hive.serde2.OpenCSVSerde'
WITH SERDEPROPERTIES ('separatorChar'=',', 'quoteChar'='"')
STORED AS TEXTFILE
LOCATION '/user/hadoop/crime_data/'
TBLPROPERTIES ('skip.header.line.count'='1');
DESCRIBE crime_data_db.crime_data;
