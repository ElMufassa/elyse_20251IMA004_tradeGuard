-- ============================================================
-- Script     : 01_fn_get_account_id.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Lookup: find the account number that belongs to an account code
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Called by : tests and procedures, so that users can type ACC-01 instead of an internal number.
-- Errors    : ORA-20003 value missing, ORA-20004 account not found

SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_get_account_id (
  p_account_code IN trading_account.account_code%TYPE
) RETURN trading_account.account_id%TYPE
IS
  v_account_id     trading_account.account_id%TYPE;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_account_code IS NULL THEN
    RAISE e_missing_value;
  END IF;

  SELECT account_id INTO v_account_id
    FROM trading_account
   WHERE account_code = UPPER(TRIM(p_account_code));   -- " acc-01 " also works

  RETURN v_account_id;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give an account code, for example ACC-01.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20004, 'Account ' || p_account_code || ' does not exist.');
END fn_get_account_id;
/

SHOW ERRORS FUNCTION fn_get_account_id

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_GET_ACCOUNT_ID';
