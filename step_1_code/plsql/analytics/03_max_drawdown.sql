-- ============================================================
-- Script     : 03_max_drawdown.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Window function 3, running SUM and running MAX: what was the worst fall of each account?
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Business question: how much did each account fall from its highest balance (maximum drawdown)?
-- Why a window function: the running SUM rebuilds the balance after every trade, the running MAX remembers the peak so far.
-- How to read it: a trader must be able to accept this fall. Two accounts can end equal, but one had a much harder road.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN month FORMAT A8
COLUMN strategy_name FORMAT A18
COLUMN pdb_name FORMAT A32

WITH equity AS (
  SELECT a.account_code, a.opening_balance, tr.trade_id, tr.closed_at,
         a.opening_balance + SUM(tr.profit_usd) OVER (PARTITION BY a.account_id ORDER BY tr.closed_at, tr.trade_id
                                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance_after
    FROM trade tr
    JOIN trading_account a ON a.account_id = tr.account_id
   WHERE tr.trade_status = 'CLOSED'
),
peaks AS (
  SELECT account_code, balance_after,
         GREATEST(opening_balance, MAX(balance_after) OVER (PARTITION BY account_code ORDER BY closed_at, trade_id
                                                            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)) AS peak_balance
    FROM equity
)
SELECT account_code,
       MAX(peak_balance) AS highest_balance,
       MIN(balance_after) AS lowest_balance,
       ROUND(MAX(100 * (peak_balance - balance_after) / peak_balance), 2) AS max_drawdown_pct
  FROM peaks
 GROUP BY account_code
 ORDER BY max_drawdown_pct DESC;

-- Evidence: PDB name, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
