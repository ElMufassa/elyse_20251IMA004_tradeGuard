-- ============================================================
-- Script     : 05_verify.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 6: queries that confirm the PDB, user, tablespaces and archive log mode
-- ============================================================
-- Run as elyse_admin inside the PDB (SQL Developer connection: user elyse_admin, password <your_password>,
-- Service name gi_20251ima004_elyse_trade_db). Run with F5 and take a screenshot of the output.

SET LINESIZE 200
SET PAGESIZE 100
SET ECHO ON
COLUMN pdb_name FORMAT A32
COLUMN connected_user FORMAT A16
COLUMN name FORMAT A32
COLUMN username FORMAT A14
COLUMN default_tablespace FORMAT A18
COLUMN temporary_tablespace FORMAT A18
COLUMN tablespace_name FORMAT A18
COLUMN quota FORMAT A12

-- Who and where (also shows the date and time for the evidence)
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV', 'SESSION_USER') AS connected_user,
       TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_at
FROM dual;

-- 1. The PDB exists and is open
SELECT con_id, name, open_mode FROM v$pdbs;

-- 2. Default and temporary tablespace of the admin user, and its quotas
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'ELYSE_ADMIN';

SELECT tablespace_name, DECODE(max_bytes, -1, 'UNLIMITED', TO_CHAR(max_bytes)) AS quota
FROM dba_ts_quotas
WHERE username = 'ELYSE_ADMIN';

-- 3. Each tablespace: size, autoextend, increment and maximum size
SELECT d.tablespace_name,
       ROUND(d.bytes / 1048576) AS size_mb,
       d.autoextensible,
       ROUND(d.increment_by * p.block_size / 1048576) AS next_mb,
       ROUND(d.maxbytes / 1048576) AS max_mb
FROM dba_data_files d,
     (SELECT TO_NUMBER(value) AS block_size FROM v$parameter WHERE name = 'db_block_size') p
WHERE d.tablespace_name LIKE 'TRADEGUARD%'
UNION ALL
SELECT t.tablespace_name,
       ROUND(t.bytes / 1048576),
       t.autoextensible,
       ROUND(t.increment_by * p.block_size / 1048576),
       ROUND(t.maxbytes / 1048576)
FROM dba_temp_files t,
     (SELECT TO_NUMBER(value) AS block_size FROM v$parameter WHERE name = 'db_block_size') p
WHERE t.tablespace_name LIKE 'TRADEGUARD%';

-- 4. Archive log mode of the database
SELECT name, log_mode FROM v$database;