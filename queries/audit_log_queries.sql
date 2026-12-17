-- ============================================================
-- Script     : audit_log_queries.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Five questions answered with the audit log
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Rows made with a test date are marked in the column REASON with "[test date ...]".

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN user_name FORMAT A14
COLUMN table_name FORMAT A16
COLUMN operation FORMAT A9
COLUMN action_time FORMAT A19
COLUMN rule_name FORMAT A36
COLUMN reason FORMAT A110
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- 1. Who tried to change data, and how often was it refused?
SELECT user_name,
       COUNT(*) AS attempts,
       COUNT(CASE WHEN result = 'ALLOWED' THEN 1 END) AS allowed,
       COUNT(CASE WHEN result = 'DENIED' THEN 1 END) AS denied,
       ROUND(100 * COUNT(CASE WHEN result = 'DENIED' THEN 1 END) / COUNT(*), 1) AS denied_pct
  FROM audit_log
 WHERE operation <> 'SET DATE'
 GROUP BY user_name
 ORDER BY denied DESC;

-- 2. Which tables are touched, and how?
SELECT table_name, operation, result, COUNT(*) AS attempts
  FROM audit_log
 WHERE operation <> 'SET DATE'
 GROUP BY table_name, operation, result
 ORDER BY table_name, operation, result;

-- 3. Which rule refuses the most?
SELECT error_code,
       CASE error_code
         WHEN -20030 THEN 'weekday or public holiday'
         WHEN -20014 THEN 'risk too high'
         WHEN -20013 THEN 'daily loss limit reached'
         WHEN -20011 THEN 'no stop-loss'
         WHEN -20010 THEN 'account not active'
         WHEN -20012 THEN 'market closed'
         ELSE 'other: wrong or missing value'
       END AS rule_name,
       COUNT(*) AS refusals
  FROM audit_log
 WHERE result = 'DENIED'
 GROUP BY error_code
 ORDER BY refusals DESC, error_code;

-- 4. The last 10 refused attempts
SELECT audit_id, user_name, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time, table_name, operation, reason
  FROM audit_log
 WHERE result = 'DENIED'
 ORDER BY audit_id DESC
 FETCH FIRST 10 ROWS ONLY;

-- 5. Control: who used a test date, and when? In normal work this list must be empty.
SELECT user_name, result, COUNT(*) AS times, TO_CHAR(MAX(action_time), 'YYYY-MM-DD HH24:MI:SS') AS last_time
  FROM audit_log
 WHERE operation = 'SET DATE'
 GROUP BY user_name, result;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
