-- ============================================================
-- Script     : 02_fn_calc_pips.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Calculation: result of a price move in pips (positive = gain, negative = loss)
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Called by : close_trade and reports.
-- Errors    : ORA-20001 pair has no trading data, ORA-20002 wrong side, ORA-20003 value missing

SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_calc_pips (
  p_pair_id      IN trade.pair_id%TYPE,
  p_side         IN trade.side%TYPE,
  p_entry_price  IN trade.entry_price%TYPE,
  p_exit_price   IN trade.exit_price%TYPE
) RETURN NUMBER
IS
  v_pip_size       pair_spec.pip_size%TYPE;
  v_move           NUMBER;
  e_missing_value  EXCEPTION;
  e_invalid_side   EXCEPTION;
BEGIN
  IF p_pair_id IS NULL OR p_side IS NULL OR p_entry_price IS NULL OR p_exit_price IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- a BUY gains when the price rises, a SELL gains when it falls
  IF p_side = 'BUY' THEN
    v_move := p_exit_price - p_entry_price;
  ELSIF p_side = 'SELL' THEN
    v_move := p_entry_price - p_exit_price;
  ELSE
    RAISE e_invalid_side;
  END IF;

  SELECT pip_size INTO v_pip_size FROM pair_spec WHERE pair_id = p_pair_id;

  RETURN ROUND(v_move / v_pip_size, 1);
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Pair, side, entry price and exit price are all required.');
  WHEN e_invalid_side THEN
    RAISE_APPLICATION_ERROR(-20002, 'The side must be BUY or SELL, not ' || p_side || '.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001, 'Pair ' || p_pair_id || ' has no pip size in PAIR_SPEC.');
END fn_calc_pips;
/

SHOW ERRORS FUNCTION fn_calc_pips

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_CALC_PIPS';
