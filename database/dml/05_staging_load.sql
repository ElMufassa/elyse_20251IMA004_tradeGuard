-- ============================================================
-- Script     : 05_staging_load.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 7: create text-only staging tables for the two raw CSV files
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
--
-- Every staging column is text, so no row can be rejected during the load.
-- The CSV files are loaded with SQL Developer's Import Data wizard (steps below),
-- using the raw files exactly as downloaded from Kaggle.

SET ECHO ON
SET LINESIZE 200

-- Re-runnable: drop the staging tables if they already exist.
BEGIN
  FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN ('STG_EURUSD_HOUR', 'STG_EURUSD_NEWS')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
  END LOOP;
END;
/

-- Columns follow the order of the CSV header: Date, Time, BO, BH, BL, BC, BCh, AO, AH, AL, AC, ACh
CREATE TABLE stg_eurusd_hour (
  date_txt  VARCHAR2(50),
  time_txt  VARCHAR2(50),
  bo        VARCHAR2(50),
  bh        VARCHAR2(50),
  bl        VARCHAR2(50),
  bc        VARCHAR2(50),
  bch       VARCHAR2(50),
  ao        VARCHAR2(50),
  ah        VARCHAR2(50),
  al        VARCHAR2(50),
  ac        VARCHAR2(50),
  ach       VARCHAR2(50)
) TABLESPACE tradeguard_data;

-- Columns follow the CSV header: (blank), Date, Title, Article
CREATE TABLE stg_eurusd_news (
  row_no    VARCHAR2(50),
  date_txt  VARCHAR2(50),
  title     VARCHAR2(1000),
  article   CLOB
) TABLESPACE tradeguard_data;

-- LOADING STEPS (SQL Developer Import Data wizard), done once per file:
--   1. In the Connections panel, expand Elyse_PDB > Tables, right-click the staging table > Import Data.
--   2. Choose the raw CSV file, for example C:\Users\RWANDA\Downloads\eurusd_hour.csv
--   3. Format: csv, Encoding UTF-8, Header ticked, Delimiter comma, Left and right enclosure ", Line terminator default.
--   4. Import method: Insert. Map the columns by position (first CSV column to first table column).
--   5. Finish, then run the count query below.

-- AFTER LOADING: row counts must equal the raw files (93,084 and 1,133)
-- SELECT COUNT(*) AS hour_rows FROM stg_eurusd_hour;
-- SELECT COUNT(*) AS news_rows FROM stg_eurusd_news;
