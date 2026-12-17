-- ============================================================
-- Script     : trace_transactions.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Trace two different transactions with SQL Trace, one file for each, ready for TKPROF
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Transaction 1, WRITE : open one trade and close it. Many small statements: lookups, risk rules, triggers, audit log.
-- Transaction 2, READ  : the daily price summary of all price bars. One large statement that returns many rows.
-- The result shows two commands that start with "tkprof". Copy them into the Windows Command Prompt.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 400
COLUMN command_1 FORMAT A300
COLUMN command_2 FORMAT A300
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- Today may be a blocked day, so use a Saturday. This is done before the trace, so it is not measured.
EXEC audit_pkg.set_test_date(DATE '2026-12-19')

-- ---------- Transaction 1: write ----------
-- The identifier becomes part of the name of the trace file, so each transaction gets its own file
ALTER SESSION SET tracefile_identifier = 'TG1_OPEN_CLOSE';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE, plan_stat => 'ALL_EXECUTIONS')

DECLARE
  v_lots     trade.lots%TYPE;        -- empty: the database calculates the size
  v_id       trade.trade_id%TYPE;
  v_profit   trade.profit_usd%TYPE;
  v_balance  trading_account.current_balance%TYPE;
BEGIN
  pr_open_trade('ACC-04', 'EURUSD', 'BUY', TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI'), 1.08133, v_lots, v_id);
  pr_close_trade(v_id, TO_DATE('2020-04-29 14:00', 'YYYY-MM-DD HH24:MI'), v_profit, v_balance);
  ROLLBACK;                          -- the trade was only for the measurement
  DBMS_OUTPUT.PUT_LINE('Transaction 1: ' || TO_CHAR(v_lots, 'FM990.00') || ' lots, profit ' || TO_CHAR(v_profit, 'FM999990.00') || ' USD');
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
SELECT 'tkprof "' || value || '" "%USERPROFILE%\Downloads\tkprof_1_open_close_trade.txt" sys=no waits=yes sort=exeela,fchela' AS command_1
  FROM v$diag_info WHERE name = 'Default Trace File';

-- ---------- Transaction 2: read ----------
ALTER SESSION SET tracefile_identifier = 'TG2_DAILY_SUMMARY';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE, plan_stat => 'ALL_EXECUTIONS')

DECLARE
  v_days  PLS_INTEGER := 0;
  v_bars  PLS_INTEGER := 0;
BEGIN
  FOR r_day IN (SELECT trade_day, bar_count, day_open, day_high, day_low, day_close FROM vw_daily_price_summary) LOOP
    v_days := v_days + 1;
    v_bars := v_bars + r_day.bar_count;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('Transaction 2: ' || v_days || ' days from ' || v_bars || ' price bars');
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
SELECT 'tkprof "' || value || '" "%USERPROFILE%\Downloads\tkprof_2_daily_summary.txt" sys=no waits=yes sort=exeela,fchela' AS command_2
  FROM v$diag_info WHERE name = 'Default Trace File';

EXEC audit_pkg.set_test_date(NULL)

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
