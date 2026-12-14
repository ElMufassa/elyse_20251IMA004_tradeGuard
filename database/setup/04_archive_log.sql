-- ============================================================
-- Script     : 04_archive_log.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 4: show the archive log mode and explain why it is a CDB setting
-- ============================================================
-- Run as SYS with the SYSDBA role, connected to the root container.
-- Do NOT enable ARCHIVELOG on the shared lab server. The enabling steps at the bottom are for your
-- own local installation only and are commented out, so this script is safe to run anywhere.

SET ECHO ON

-- WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR A SINGLE PDB:
-- All pluggable databases in a container database share the same instance, the same redo log
-- files and the same control files. Archiving copies those redo logs, so it is a property of the
-- whole CDB and not of one PDB. Changing the mode needs SYSDBA access and a restart of the CDB,
-- which would affect every PDB at once.

-- Archive logging belongs to the whole CDB, so check it from the root container.
ALTER SESSION SET CONTAINER = CDB$ROOT;
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container FROM dual;
SELECT name, cdb, log_mode FROM v$database;
SELECT instance_name, archiver, status FROM v$instance;

-- LOCAL INSTALLATION ONLY. Run these in SQL*Plus (sqlplus / as sysdba), because SQL Developer
-- cannot shut down and start up the database. Remove the leading "--" to use them.
-- SHUTDOWN IMMEDIATE
-- STARTUP MOUNT
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- SELECT name, log_mode FROM v$database;