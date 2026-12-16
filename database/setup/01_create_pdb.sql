-- ============================================================
-- Script     : 01_create_pdb.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 1: create the pluggable database, open it and save its state
-- ============================================================
-- Run as SYS with the SYSDBA role, connected to the root container (connection Root_SYS), press F5.
-- SQL Developer asks for admin_password: type the password of the PDB's first admin user.
-- The password is never written in this file.
-- Re-runnable: if the PDB already exists, nothing is created or changed.

SET ECHO ON
SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
COLUMN name FORMAT A32
COLUMN con_name FORMAT A32
COLUMN open_mode FORMAT A12
DEFINE pdb_name = 'gi_20251ima004_elyse_trade_db'

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- 1. Create the PDB from the seed. The files go in a new folder next to the seed folder, found automatically.
DECLARE
  v_count   NUMBER;
  v_file    VARCHAR2(500);
  v_sep     VARCHAR2(1);
  v_seed    VARCHAR2(500);
  v_target  VARCHAR2(500);
BEGIN
  SELECT COUNT(*) INTO v_count FROM v$pdbs WHERE name = UPPER('&pdb_name');
  IF v_count > 0 THEN
    DBMS_OUTPUT.PUT_LINE('The PDB already exists: nothing was created.');
  ELSE
    SELECT MIN(name) INTO v_file
      FROM v$datafile
     WHERE con_id = (SELECT con_id FROM v$containers WHERE name = 'PDB$SEED');
    v_sep    := CASE WHEN INSTR(v_file, '\') > 0 THEN '\' ELSE '/' END;
    v_seed   := SUBSTR(v_file, 1, INSTR(v_file, v_sep, -1));
    v_target := SUBSTR(v_seed, 1, INSTR(v_seed, v_sep, -1, 2)) || '&pdb_name' || v_sep;
    EXECUTE IMMEDIATE 'CREATE PLUGGABLE DATABASE &pdb_name'
      || ' ADMIN USER pdb_setup IDENTIFIED BY "&admin_password"'
      || ' FILE_NAME_CONVERT = (''' || v_seed || ''', ''' || v_target || ''')';
    DBMS_OUTPUT.PUT_LINE('PDB created.');
  END IF;
END;
/

-- 2. Open it (only if it is not open) and save the state, so it opens by itself after a restart
DECLARE
  v_mode VARCHAR2(20);
BEGIN
  SELECT open_mode INTO v_mode FROM v$pdbs WHERE name = UPPER('&pdb_name');
  IF v_mode <> 'READ WRITE' THEN
    EXECUTE IMMEDIATE 'ALTER PLUGGABLE DATABASE &pdb_name OPEN';
  END IF;
  EXECUTE IMMEDIATE 'ALTER PLUGGABLE DATABASE &pdb_name SAVE STATE';
END;
/

-- 3. Check: the PDB must be READ WRITE and its saved state must be OPEN
SELECT name, open_mode FROM v$pdbs;
SELECT con_name, state FROM dba_pdb_saved_states;
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS date_time FROM dual;
