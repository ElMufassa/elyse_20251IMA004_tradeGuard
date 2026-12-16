-- ============================================================
-- Script     : 04_strategy_comparison.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Window function 4, RANK and RATIO_TO_REPORT: which strategy works best?
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Business question: which strategy gives the best average result, and how much is each one used?
-- Why a window function: RANK orders the groups, RATIO_TO_REPORT gives each group's share of the total.
-- How to read it: the average is in pips, not dollars, so that large accounts do not decide the answer.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN month FORMAT A8
COLUMN strategy_name FORMAT A18
COLUMN pdb_name FORMAT A32

SELECT NVL(s.strategy_name, '(not recorded)') AS strategy_name,
       COUNT(*) AS trades,
       ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (), 1) AS share_pct,
       ROUND(100 * COUNT(CASE WHEN tr.profit_usd > 0 THEN 1 END) / COUNT(*), 1) AS win_rate_pct,
       ROUND(AVG(fn_calc_pips(tr.pair_id, tr.side, tr.entry_price, tr.exit_price)), 2) AS avg_pips,
       RANK() OVER (ORDER BY AVG(fn_calc_pips(tr.pair_id, tr.side, tr.entry_price, tr.exit_price)) DESC) AS strategy_rank
  FROM trade tr
  LEFT JOIN strategy s ON s.strategy_id = tr.strategy_id
 WHERE tr.trade_status = 'CLOSED'
 GROUP BY NVL(s.strategy_name, '(not recorded)')
 ORDER BY strategy_rank;

-- Evidence: PDB name, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
