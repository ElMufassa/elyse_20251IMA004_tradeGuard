-- ============================================================
-- Script     : 05_losing_streak.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Window function 5, ROW_NUMBER: what is the longest series of losing trades of each account?
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Business question: how many trades in a row did each account lose, and what did that series cost?
-- Why a window function: two ROW_NUMBERs count all trades and only the losing ones. While an account keeps losing,
--                        both grow together, so their difference stays the same and identifies one series.
-- How to read it: a long series is when traders break their rules. It helps to choose a good limit.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN month FORMAT A8
COLUMN strategy_name FORMAT A18
COLUMN pdb_name FORMAT A32

WITH numbered AS (
  SELECT a.account_code, tr.closed_at, tr.profit_usd,
         CASE WHEN tr.profit_usd < 0 THEN 'LOSS' ELSE 'OTHER' END AS outcome,
         ROW_NUMBER() OVER (PARTITION BY a.account_code ORDER BY tr.closed_at, tr.trade_id)
       - ROW_NUMBER() OVER (PARTITION BY a.account_code, CASE WHEN tr.profit_usd < 0 THEN 'LOSS' ELSE 'OTHER' END
                            ORDER BY tr.closed_at, tr.trade_id) AS series_no
    FROM trade tr
    JOIN trading_account a ON a.account_id = tr.account_id
   WHERE tr.trade_status = 'CLOSED'
),
series AS (
  SELECT account_code, COUNT(*) AS losses_in_a_row, SUM(profit_usd) AS lost_usd, MIN(closed_at) AS first_loss, MAX(closed_at) AS last_loss,
         ROW_NUMBER() OVER (PARTITION BY account_code ORDER BY COUNT(*) DESC, MIN(closed_at)) AS position_no
    FROM numbered
   WHERE outcome = 'LOSS'
   GROUP BY account_code, series_no
)
SELECT account_code, losses_in_a_row, lost_usd, TO_CHAR(first_loss, 'YYYY-MM-DD') AS first_loss, TO_CHAR(last_loss, 'YYYY-MM-DD') AS last_loss
  FROM series
 WHERE position_no = 1
 ORDER BY losses_in_a_row DESC, account_code;

-- Evidence: PDB name, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
