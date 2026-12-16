-- ============================================================
-- Script     : 02_risk_pkg_body.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Package RISK_PKG, body: the code of the risk rules, with two private subprograms
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Private (not in the specification, so nobody outside can call them): get_start_balance, assert_account_active.
-- Errors    : ORA-20001 pair has no trading data     ORA-20011 no stop-loss
--             ORA-20002 wrong side                   ORA-20012 market closed
--             ORA-20003 value missing                ORA-20013 daily loss limit reached
--             ORA-20004 account not found            ORA-20014 risk above the limit
--             ORA-20010 account not active           ORA-20015 stop-loss on the wrong side
--                                                    ORA-20016 trade too small

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PACKAGE BODY risk_pkg AS

  -- PRIVATE: balance of the account when the day started
  FUNCTION get_start_balance (
    p_account_id  IN trade.account_id%TYPE,
    p_day         IN DATE
  ) RETURN NUMBER
  IS
    v_balance  trading_account.opening_balance%TYPE;
    v_profit   NUMBER;
  BEGIN
    SELECT opening_balance INTO v_balance FROM trading_account WHERE account_id = p_account_id;
    SELECT NVL(SUM(profit_usd), 0) INTO v_profit
      FROM trade
     WHERE account_id = p_account_id AND closed_at < TRUNC(p_day);
    RETURN v_balance + v_profit;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20004, 'Account number ' || p_account_id || ' does not exist.');
  END get_start_balance;

  -- PRIVATE: stops if the account may not trade
  PROCEDURE assert_account_active (
    p_account_id IN trade.account_id%TYPE
  )
  IS
    v_status      trading_account.account_status%TYPE;
    e_not_active  EXCEPTION;
  BEGIN
    SELECT account_status INTO v_status FROM trading_account WHERE account_id = p_account_id;
    IF v_status <> 'ACTIVE' THEN
      RAISE e_not_active;
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20004, 'Account number ' || p_account_id || ' does not exist.');
    WHEN e_not_active THEN
      RAISE_APPLICATION_ERROR(-20010, 'Trade refused: the account is ' || v_status || '. Only an ACTIVE account can trade.');
  END assert_account_active;

  FUNCTION calc_risk_usd (
    p_pair_id      IN trade.pair_id%TYPE,
    p_lots         IN trade.lots%TYPE,
    p_entry_price  IN trade.entry_price%TYPE,
    p_stop_loss    IN trade.stop_loss%TYPE
  ) RETURN NUMBER
  IS
    v_contract_size  pair_spec.contract_size%TYPE;
  BEGIN
    SELECT contract_size INTO v_contract_size FROM pair_spec WHERE pair_id = p_pair_id;
    RETURN ABS(p_entry_price - p_stop_loss) * p_lots * v_contract_size;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20001, 'Pair ' || p_pair_id || ' has no contract size in PAIR_SPEC.');
  END calc_risk_usd;

  FUNCTION get_daily_loss (
    p_account_id  IN trade.account_id%TYPE,
    p_day         IN DATE
  ) RETURN NUMBER
  IS
    v_result         NUMBER;
    e_missing_value  EXCEPTION;
  BEGIN
    IF p_account_id IS NULL OR p_day IS NULL THEN
      RAISE e_missing_value;
    END IF;
    -- a date range (not TRUNC(closed_at)) lets Oracle use the index idx_trade_account_closed
    SELECT NVL(SUM(profit_usd), 0) INTO v_result
      FROM trade
     WHERE account_id = p_account_id
       AND closed_at >= TRUNC(p_day) AND closed_at < TRUNC(p_day) + 1;
    RETURN GREATEST(-v_result, 0);
  EXCEPTION
    WHEN e_missing_value THEN
      RAISE_APPLICATION_ERROR(-20003, 'Account and day are both required.');
  END get_daily_loss;

  FUNCTION get_daily_limit (
    p_account_id  IN trade.account_id%TYPE,
    p_day         IN DATE
  ) RETURN NUMBER
  IS
    v_max_daily_loss_pct  risk_rule.max_daily_loss_pct%TYPE;
  BEGIN
    SELECT max_daily_loss_pct INTO v_max_daily_loss_pct FROM risk_rule WHERE account_id = p_account_id;
    RETURN get_start_balance(p_account_id, p_day) * v_max_daily_loss_pct / 100;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20004, 'Account number ' || p_account_id || ' does not exist or has no risk rule.');
  END get_daily_limit;

  PROCEDURE check_new_trade (
    p_account_id   IN trade.account_id%TYPE,
    p_pair_id      IN trade.pair_id%TYPE,
    p_side         IN trade.side%TYPE,
    p_lots         IN trade.lots%TYPE,
    p_opened_at    IN trade.opened_at%TYPE,
    p_entry_price  IN trade.entry_price%TYPE,
    p_stop_loss    IN trade.stop_loss%TYPE
  )
  IS
    v_max_lots         NUMBER;
    e_missing_value    EXCEPTION;
    e_invalid_side     EXCEPTION;
    e_no_stop_loss     EXCEPTION;
    e_wrong_stop_side  EXCEPTION;
    e_market_closed    EXCEPTION;
    e_daily_limit      EXCEPTION;
    e_too_small        EXCEPTION;
    e_risk_too_high    EXCEPTION;
  BEGIN
    -- 1. Is the request complete and logical?
    IF p_stop_loss IS NULL THEN
      RAISE e_no_stop_loss;
    END IF;
    IF p_account_id IS NULL OR p_pair_id IS NULL OR p_side IS NULL OR p_lots IS NULL
       OR p_opened_at IS NULL OR p_entry_price IS NULL THEN
      RAISE e_missing_value;
    END IF;
    IF p_side NOT IN ('BUY', 'SELL') THEN
      RAISE e_invalid_side;
    END IF;
    IF (p_side = 'BUY' AND p_stop_loss >= p_entry_price) OR (p_side = 'SELL' AND p_stop_loss <= p_entry_price) THEN
      RAISE e_wrong_stop_side;
    END IF;

    -- 2. May this account trade now?
    assert_account_active(p_account_id);
    IF fn_is_market_open(p_pair_id, p_opened_at) = 'N' THEN
      RAISE e_market_closed;
    END IF;
    IF get_daily_loss(p_account_id, p_opened_at) >= get_daily_limit(p_account_id, p_opened_at) THEN
      RAISE e_daily_limit;
    END IF;

    -- 3. Is the size allowed?
    IF p_lots < c_min_lots THEN
      RAISE e_too_small;
    END IF;
    v_max_lots := fn_calc_position_size(p_account_id, p_pair_id, p_entry_price, p_stop_loss);
    IF p_lots > v_max_lots THEN
      RAISE e_risk_too_high;
    END IF;
  EXCEPTION
    WHEN e_no_stop_loss THEN
      RAISE_APPLICATION_ERROR(-20011, 'Trade refused: every trade needs a stop-loss.');
    WHEN e_missing_value THEN
      RAISE_APPLICATION_ERROR(-20003, 'Account, pair, side, lots, date and entry price are all required.');
    WHEN e_invalid_side THEN
      RAISE_APPLICATION_ERROR(-20002, 'The side must be BUY or SELL, not ' || p_side || '.');
    WHEN e_wrong_stop_side THEN
      RAISE_APPLICATION_ERROR(-20015, 'Trade refused: the stop-loss must be below the entry for a BUY and above it for a SELL.');
    WHEN e_market_closed THEN
      RAISE_APPLICATION_ERROR(-20012, 'Trade refused: the market was closed on ' || TO_CHAR(p_opened_at, 'Dy DD Mon YYYY HH24:MI') || '.');
    WHEN e_daily_limit THEN
      RAISE_APPLICATION_ERROR(-20013, 'Trade refused: the daily loss limit of this account is reached.');
    WHEN e_too_small THEN
      RAISE_APPLICATION_ERROR(-20016, 'Trade refused: the smallest trade is ' || TO_CHAR(c_min_lots, 'FM0.00')
                                      || ' lot. The account is too small for a stop-loss this far away.');
    WHEN e_risk_too_high THEN
      RAISE_APPLICATION_ERROR(-20014, 'Trade refused: ' || TO_CHAR(p_lots, 'FM999990.00') || ' lots risks '
                                      || TO_CHAR(calc_risk_usd(p_pair_id, p_lots, p_entry_price, p_stop_loss), 'FM999999990.00')
                                      || ' USD. The largest size allowed is ' || TO_CHAR(v_max_lots, 'FM999990.00') || ' lots.');
  END check_new_trade;

END risk_pkg;
/

SHOW ERRORS PACKAGE BODY risk_pkg

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'RISK_PKG';
