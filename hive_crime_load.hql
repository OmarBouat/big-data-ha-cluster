-- Create and use crime_data_db
CREATE DATABASE IF NOT EXISTS crime_data_db
COMMENT 'LAPD Crime Data from 2020 to 2024'
LOCATION '/user/hive/warehouse/crime_data_db.db';

USE crime_data_db;

-- Drop existing table if re-running
DROP TABLE IF EXISTS crime_data;

-- Create external table mapped to the CSV in HDFS.
-- Using OpenCSVSerde for proper comma parsing and quoting.
CREATE EXTERNAL TABLE crime_data (
    dr_no              BIGINT,
    date_rptd          STRING,
    date_occ           STRING,
    time_occ           INT,
    area               INT,
    area_name          STRING,
    rpt_dist_no        INT,
    part_1_2           INT,
    crm_cd             INT,
    crm_cd_desc        STRING,
    mocodes            STRING,
    vict_age           INT,
    vict_sex           STRING,
    vict_descent       STRING,
    premis_cd          INT,
    premis_desc        STRING,
    weapon_used_cd     INT,
    weapon_desc        STRING,
    status             STRING,
    status_desc        STRING,
    crm_cd_1           INT,
    crm_cd_2           INT,
    crm_cd_3           INT,
    crm_cd_4           INT,
    location           STRING,
    cross_street       STRING,
    lat                DOUBLE,
    lon                DOUBLE
)
ROW FORMAT SERDE 'org.apache.hadoop.hive.serde2.OpenCSVSerde'
WITH SERDEPROPERTIES (
    'separatorChar' = ',',
    'quoteChar' = '"'
)
STORED AS TEXTFILE
LOCATION '/user/hadoop/crime_data/'
TBLPROPERTIES ('skip.header.line.count' = '1');

-- Verify
SHOW TABLES;
DESCRIBE crime_data;
