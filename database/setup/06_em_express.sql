-- ============================================================
-- Script     : 06_em_express.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 5: set the EM Express HTTPS port for the PDB (extra script)
-- ============================================================
-- Run as SYS with the SYSDBA role, connected to the root container.
-- Port 55xx where xx = last two digits of the student ID (20251IMA004), so the port is 5504.
-- Then open https://localhost:5504/em and log in as elyse_admin.
-- If EM Express is not available on this Oracle version, use SQL Developer's DBA panel instead
-- and show the same information (PDB name, user, tablespaces).

SET ECHO ON
SET DEFINE ON
SET VERIFY OFF
DEFINE pdb_name = 'gi_20251ima004_elyse_trade_db'

ALTER SESSION SET CONTAINER = &pdb_name;
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container FROM dual;

EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5504);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;
