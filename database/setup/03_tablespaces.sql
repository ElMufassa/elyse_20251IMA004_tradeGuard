-- ============================================================
-- Script     : 03_tablespaces.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 3: create the data, index and temporary tablespaces and set the user defaults
-- ============================================================
-- Run as SYS with the SYSDBA role, connected to the root container, after 02_create_user.sql.

SET ECHO ON
SET DEFINE ON
SET VERIFY OFF
DEFINE pdb_name = 'gi_20251ima004_elyse_trade_db'

ALTER SESSION SET CONTAINER = &pdb_name;
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container FROM dual;

-- The files go in the same folder as the PDB's SYSTEM file, found automatically.
DECLARE
  v_dir VARCHAR2(500);
BEGIN
  SELECT SUBSTR(file_name, 1, GREATEST(INSTR(file_name, '/', -1), INSTR(file_name, '\', -1)))
    INTO v_dir
    FROM dba_data_files
   WHERE tablespace_name = 'SYSTEM';

  -- Data tablespace
  EXECUTE IMMEDIATE 'CREATE TABLESPACE tradeguard_data DATAFILE ''' || v_dir || 'tradeguard_data01.dbf'' SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G';

  -- Index tablespace
  EXECUTE IMMEDIATE 'CREATE TABLESPACE tradeguard_idx DATAFILE ''' || v_dir || 'tradeguard_idx01.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';

  -- Temporary tablespace
  EXECUTE IMMEDIATE 'CREATE TEMPORARY TABLESPACE tradeguard_temp TEMPFILE ''' || v_dir || 'tradeguard_temp01.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';
END;
/

-- Defaults and quotas for the admin user
ALTER USER elyse_admin
  DEFAULT TABLESPACE tradeguard_data
  TEMPORARY TABLESPACE tradeguard_temp
  QUOTA UNLIMITED ON tradeguard_data
  QUOTA UNLIMITED ON tradeguard_idx;
