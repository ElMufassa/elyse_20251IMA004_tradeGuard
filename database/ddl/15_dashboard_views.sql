-- ============================================================
-- Script     : 15_dashboard_views.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Phase VII: three read-only views for the Power BI dashboard, and one user that can read only these views
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- SQL Developer asks for one password, for the new user TG_DASHBOARD. Choose it yourself. It is never saved in this file.
-- Run ONCE. To start again: DROP USER tg_dashboard; DROP ROLE tg_dashboard_role;
-- Why views: Power BI only reads results. The calculations stay in the database, and the tables stay closed.

SET ECHO OFF
SET VERIFY OFF
SET DEFINE ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN check_name FORMAT A58
COLUMN grantee FORMAT A18
COLUMN object_name FORMAT A22
COLUMN privilege FORMAT A10
COLUMN username FORMAT A14
COLUMN service_name FORMAT A50
COLUMN profile FORMAT A12
COLUMN account_status FORMAT A14
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- 1. One row per account
CREATE OR REPLACE VIEW vw_dash_accounts AS
SELECT a.account_code, t.alias AS trader_alias, t.experience_level, a.account_status, a.opening_balance, a.current_balance,
       ROUND(100 * (a.current_balance - a.opening_balance) / a.opening_balance, 2) AS return_pct
  FROM trading_account a
  JOIN trader t ON t.trader_id = a.trader_id
  WITH READ ONLY;

-- 2. One row per closed trade, with the balance after it and the fall from the highest balance so far (drawdown)
CREATE OR REPLACE VIEW vw_dash_trades AS
WITH equity AS (
  SELECT tr.trade_id, a.account_code, a.opening_balance, p.pair_code, NVL(s.strategy_name, '(not recorded)') AS strategy_name,
         tr.side, tr.lots, tr.opened_at, tr.closed_at, tr.profit_usd,
         a.opening_balance + SUM(tr.profit_usd) OVER (PARTITION BY a.account_id ORDER BY tr.closed_at, tr.trade_id
                                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance_after
    FROM trade tr
    JOIN trading_account a ON a.account_id = tr.account_id
    JOIN currency_pair p ON p.pair_id = tr.pair_id
    LEFT JOIN strategy s ON s.strategy_id = tr.strategy_id
   WHERE tr.trade_status = 'CLOSED'
),
peaks AS (
  SELECT e.*, GREATEST(e.opening_balance, MAX(e.balance_after) OVER (PARTITION BY e.account_code ORDER BY e.closed_at, e.trade_id
                                                                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)) AS peak_balance
    FROM equity e
)
SELECT trade_id, account_code, pair_code, strategy_name, side, lots, opened_at, closed_at,
       TRUNC(closed_at, 'MM') AS close_month,
       profit_usd,
       CASE WHEN profit_usd > 0 THEN 1 ELSE 0 END AS is_win,
       balance_after,
       ROUND(100 * (peak_balance - balance_after) / peak_balance, 2) AS drawdown_pct
  FROM peaks
  WITH READ ONLY;

-- 3. One row per attempt in the audit log. Attempts made with a test date are marked, so the dashboard can hide them.
CREATE OR REPLACE VIEW vw_dash_audit AS
SELECT audit_id, user_name, CAST(action_time AS DATE) AS action_time, TRUNC(CAST(action_time AS DATE)) AS action_day,
       table_name, operation, result,
       CASE error_code
         WHEN -20030 THEN 'Weekday or public holiday'
         WHEN -20014 THEN 'Risk too high'
         WHEN -20013 THEN 'Daily loss limit reached'
         WHEN -20011 THEN 'No stop-loss'
         WHEN -20010 THEN 'Account not active'
         WHEN -20012 THEN 'Market closed'
         ELSE CASE WHEN result = 'DENIED' THEN 'Other: wrong or missing value' END
       END AS rule_name,
       CASE WHEN reason LIKE '%[test date%' THEN 'Test' ELSE 'Real date' END AS attempt_type,
       reason
  FROM audit_log
 WHERE operation <> 'SET DATE'
  WITH READ ONLY;

-- 4. A user for Power BI that can read these three views and nothing else
CREATE ROLE tg_dashboard_role;
GRANT CREATE SESSION TO tg_dashboard_role;
GRANT SELECT ON vw_dash_accounts TO tg_dashboard_role;
GRANT SELECT ON vw_dash_trades   TO tg_dashboard_role;
GRANT SELECT ON vw_dash_audit    TO tg_dashboard_role;
CREATE USER tg_dashboard IDENTIFIED BY "&dashboard_password" PROFILE tg_profile;
GRANT tg_dashboard_role TO tg_dashboard;

-- 5. Checks: the three numbers of differences must be 0
SELECT 'Closed trades: table minus view' AS check_name,
       (SELECT COUNT(*) FROM trade WHERE trade_status = 'CLOSED') - (SELECT COUNT(*) FROM vw_dash_trades) AS difference FROM dual
UNION ALL
SELECT 'Net profit: view minus change of the balances',
       (SELECT SUM(profit_usd) FROM vw_dash_trades) - (SELECT SUM(current_balance - opening_balance) FROM vw_dash_accounts) FROM dual
UNION ALL
SELECT 'Attempts: audit log minus view',
       (SELECT COUNT(*) FROM audit_log WHERE operation <> 'SET DATE') - (SELECT COUNT(*) FROM vw_dash_audit) FROM dual;

-- The numbers the dashboard must show
SELECT COUNT(*) AS closed_trades, SUM(profit_usd) AS net_profit_usd, ROUND(100 * AVG(is_win), 2) AS win_rate_pct, MAX(drawdown_pct) AS max_drawdown_pct
  FROM vw_dash_trades;

SELECT attempt_type, result, COUNT(*) AS attempts FROM vw_dash_audit GROUP BY attempt_type, result ORDER BY attempt_type, result;

SELECT username, profile, account_status FROM dba_users WHERE username = 'TG_DASHBOARD';

SELECT grantee, table_name AS object_name, privilege FROM dba_tab_privs WHERE grantee = 'TG_DASHBOARD_ROLE' ORDER BY table_name;

-- The name of the service for Power BI. The server box needs: localhost:1521/<service_name>
SELECT SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service_name FROM dual;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
