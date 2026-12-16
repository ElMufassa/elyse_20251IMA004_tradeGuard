-- ============================================================
-- Script     : 03_fn_calc_position_size.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Calculation: largest trade size (in lots) that respects the risk limit of the account
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Formula   : lots = (balance x max risk % / 100) / (distance between entry and stop x contract size)
-- Called by : open_trade, and traders before they open a trade.
-- Returns 0 when the account is too small for even the smallest trade (0.01 lot) at that stop distance.
-- Errors    : ORA-20001 pair has no trading data, ORA-20003 value missing, ORA-20004 account not found,
--             ORA-20005 stop-loss equal to the entry price

SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_calc_position_size (
  p_account_id   IN trade.account_id%TYPE,
  p_pair_id      IN trade.pair_id%TYPE,
  p_entry_price  IN trade.entry_price%TYPE,
  p_stop_loss    IN trade.stop_loss%TYPE
) RETURN NUMBER
IS
  v_balance        trading_account.current_balance%TYPE;
  v_max_risk_pct   risk_rule.max_risk_pct%TYPE;
  v_contract_size  pair_spec.contract_size%TYPE;
  v_risk_usd       NUMBER;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_account_id IS NULL OR p_pair_id IS NULL OR p_entry_price IS NULL OR p_stop_loss IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- own block: here NO_DATA_FOUND can only mean that the account is missing
  BEGIN
    SELECT a.current_balance, r.max_risk_pct
      INTO v_balance, v_max_risk_pct
      FROM trading_account a JOIN risk_rule r ON r.account_id = a.account_id
     WHERE a.account_id = p_account_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20004, 'Account number ' || p_account_id || ' does not exist or has no risk rule.');
  END;

  SELECT contract_size INTO v_contract_size FROM pair_spec WHERE pair_id = p_pair_id;

  v_risk_usd := v_balance * v_max_risk_pct / 100;
  -- TRUNC and not ROUND: rounding up would risk more than the limit
  RETURN TRUNC(v_risk_usd / (ABS(p_entry_price - p_stop_loss) * v_contract_size), 2);
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Account, pair, entry price and stop-loss are all required.');
  WHEN ZERO_DIVIDE THEN
    RAISE_APPLICATION_ERROR(-20005, 'The stop-loss cannot be equal to the entry price.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001, 'Pair ' || p_pair_id || ' has no contract size in PAIR_SPEC.');
END fn_calc_position_size;
/

SHOW ERRORS FUNCTION fn_calc_position_size

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_CALC_POSITION_SIZE';
