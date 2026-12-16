-- ============================================================
-- Script     : 02_create_user.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 2: create the PDB admin user elyse_admin with the DBA role
-- ============================================================
-- Run as SYS with the SYSDBA role, connected to the root container, after 01_create_pdb.sql.
-- SQL Developer asks for admin_password (lab convention in the Phase III brief). It is never written in this file.
-- Never use weak passwords on a real system.

SET ECHO ON
SET DEFINE ON
SET VERIFY OFF
DEFINE pdb_name = 'gi_20251ima004_elyse_trade_db'

ALTER SESSION SET CONTAINER = &pdb_name;
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container FROM dual;

-- Re-runnable: creates the user if it does not exist, otherwise just resets the password.
DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = 'ELYSE_ADMIN';
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER elyse_admin IDENTIFIED BY "&&admin_password"';
  ELSE
    EXECUTE IMMEDIATE 'ALTER USER elyse_admin IDENTIFIED BY "&&admin_password"';
  END IF;
END;
/

UNDEFINE admin_password

GRANT DBA TO elyse_admin;

-- Test: create a new connection in SQL Developer with username elyse_admin, password <your_password>,
-- Service name gi_20251ima004_elyse_trade_db, then run:
--   SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') FROM dual;
-- and take a screenshot.