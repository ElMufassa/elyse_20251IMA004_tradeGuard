-- ============================================================
-- Script     : 05_fn_get_win_rate.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Calculation: percentage of closed trades of an account that made a profit
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Called by : reports and the Phase VII dashboard.
-- Returns NULL when the account has no closed trade yet: "unknown" is more honest than 0 %.
-- Errors    : ORA-20003 value missing, ORA-20004 account not found

SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_get_win_rate (
  p_account_id IN trade.account_id%TYPE
) RETURN NUMBER
IS
  v_found              PLS_INTEGER;
  v_closed             PLS_INTEGER;
  v_wins               PLS_INTEGER;
  e_missing_value      EXCEPTION;
  e_account_not_found  EXCEPTION;
BEGIN
  IF p_account_id IS NULL THEN
    RAISE e_missing_value;
  END IF;

  SELECT COUNT(*) INTO v_found FROM trading_account WHERE account_id = p_account_id;
  IF v_found = 0 THEN
    RAISE e_account_not_found;
  END IF;

  SELECT COUNT(*), COUNT(CASE WHEN profit_usd > 0 THEN 1 END)
    INTO v_closed, v_wins
    FROM trade
   WHERE account_id = p_account_id
     AND trade_status = 'CLOSED';

  RETURN ROUND(100 * v_wins / v_closed, 2);
EXCEPTION
  WHEN ZERO_DIVIDE THEN
    RETURN NULL;   -- no closed trade yet
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give an account number.');
  WHEN e_account_not_found THEN
    RAISE_APPLICATION_ERROR(-20004, 'Account number ' || p_account_id || ' does not exist.');
END fn_get_win_rate;
/

SHOW ERRORS FUNCTION fn_get_win_rate

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_GET_WIN_RATE';
