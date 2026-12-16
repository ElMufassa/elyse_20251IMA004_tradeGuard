-- ============================================================
-- Script     : 01_account_ranking.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Window function 1, RANK: which accounts perform best for their size?
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Business question: which accounts earn the most compared with the money they started with?
-- Why a window function: RANK compares each account with all the others without losing the detail rows.
-- How to read it: the percentage is fair between a 2,000 and a 50,000 USD account, the amount in dollars is not.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN month FORMAT A8
COLUMN strategy_name FORMAT A18
COLUMN pdb_name FORMAT A32

SELECT a.account_code, t.alias, a.opening_balance, a.current_balance,
       ROUND(100 * (a.current_balance - a.opening_balance) / a.opening_balance, 2) AS return_pct,
       fn_get_win_rate(a.account_id) AS win_rate_pct,
       RANK() OVER (ORDER BY (a.current_balance - a.opening_balance) / a.opening_balance DESC) AS return_rank
  FROM trading_account a
  JOIN trader t ON t.trader_id = a.trader_id
 ORDER BY return_rank;

-- Evidence: PDB name, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
