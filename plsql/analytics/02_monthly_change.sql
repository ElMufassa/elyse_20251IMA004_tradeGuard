-- ============================================================
-- Script     : 02_monthly_change.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Window function 2, LAG: is the result better or worse than the month before?
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Business question: how did the total result of all accounts change from one month to the next?
-- Why a window function: LAG brings the value of the previous row next to the current one, without a self-join.
-- How to read it: the first month has no month before it, so its change is empty (NULL).

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN month FORMAT A8
COLUMN strategy_name FORMAT A18
COLUMN pdb_name FORMAT A32

WITH monthly AS (
  SELECT TRUNC(closed_at, 'MM') AS month_start, COUNT(*) AS trades, SUM(profit_usd) AS net_profit
    FROM trade
   WHERE trade_status = 'CLOSED'
   GROUP BY TRUNC(closed_at, 'MM')
)
SELECT TO_CHAR(month_start, 'YYYY-MM') AS month, trades, net_profit,
       LAG(net_profit) OVER (ORDER BY month_start) AS previous_month,
       net_profit - LAG(net_profit) OVER (ORDER BY month_start) AS change_usd
  FROM monthly
 ORDER BY month_start;

-- Evidence: PDB name, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
