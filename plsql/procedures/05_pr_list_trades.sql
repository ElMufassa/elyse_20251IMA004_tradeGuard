-- ============================================================
-- Script     : 05_pr_list_trades.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : List the closed trades of an account, sorted by a column the user chooses, safely
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- This is the only stored code of the project that builds SQL as text (dynamic SQL). It needs it, because the name of a
-- column cannot be a bind variable. So it is also the only place where SQL injection could happen. Two protections:
--   1. VALUES (account, number of rows) are bind variables: Oracle reads them as data, never as part of the command.
--   2. The COLUMN and the DIRECTION are compared with a fixed list. The text of the user is never put in the command.
-- Parameters: p_trades is OUT, a cursor the program can read. p_max_rows is between 1 and 100.
-- Errors    : ORA-20003 value missing, ORA-20004 account not found, ORA-20040 sort order not allowed

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PROCEDURE pr_list_trades (
  p_account_code  IN  trading_account.account_code%TYPE,
  p_trades        OUT SYS_REFCURSOR,
  p_order_by      IN  VARCHAR2 DEFAULT 'CLOSED_AT',
  p_direction     IN  VARCHAR2 DEFAULT 'DESC',
  p_max_rows      IN  PLS_INTEGER DEFAULT 10
)
IS
  c_most_rows     CONSTANT PLS_INTEGER := 100;
  v_account_id    trade.account_id%TYPE;
  v_column        VARCHAR2(20);
  v_direction     VARCHAR2(4);
  v_max_rows      PLS_INTEGER := LEAST(GREATEST(NVL(p_max_rows, 10), 1), c_most_rows);
  e_not_allowed   EXCEPTION;
BEGIN
  v_account_id := fn_get_account_id(p_account_code);

  -- Fixed lists: anything else gives NULL and is refused
  v_column := CASE UPPER(TRIM(p_order_by))
                WHEN 'CLOSED_AT'  THEN 'closed_at'
                WHEN 'OPENED_AT'  THEN 'opened_at'
                WHEN 'LOTS'       THEN 'lots'
                WHEN 'PROFIT_USD' THEN 'profit_usd'
              END;
  v_direction := CASE UPPER(TRIM(p_direction)) WHEN 'ASC' THEN 'ASC' WHEN 'DESC' THEN 'DESC' END;
  IF v_column IS NULL OR v_direction IS NULL THEN
    RAISE e_not_allowed;
  END IF;

  OPEN p_trades FOR
    'SELECT trade_id, opened_at, closed_at, side, lots, profit_usd FROM trade'
    || ' WHERE account_id = :account_id AND trade_status = :status'
    || ' ORDER BY ' || v_column || ' ' || v_direction || ', trade_id'
    || ' FETCH FIRST :max_rows ROWS ONLY'
    USING v_account_id, 'CLOSED', v_max_rows;
EXCEPTION
  WHEN e_not_allowed THEN
    RAISE_APPLICATION_ERROR(-20040, 'Sort by CLOSED_AT, OPENED_AT, LOTS or PROFIT_USD, in the direction ASC or DESC.');
END pr_list_trades;
/

SHOW ERRORS PROCEDURE pr_list_trades

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PR_LIST_TRADES';
