-- ============================================================
-- Script     : 01_pr_open_trade.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Open a trade at the real market price, only if it respects every risk rule
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Parameters: p_lots is IN OUT. Give a size and it is checked. Give NULL and the largest safe size comes back.
--             p_trade_id is OUT: the number of the new trade.
-- COMMIT    : not here. The program that calls it decides, so several operations can be one transaction.
-- Audit     : a refused trade is written in AUDIT_LOG (Phase VI). Run the script again after AUDIT_PKG is created.
-- Errors    : those of RISK_PKG, and ORA-20006 unknown pair, ORA-20007 unknown strategy, ORA-20017 wrong take-profit

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PROCEDURE pr_open_trade (
  p_account_code   IN     trading_account.account_code%TYPE,
  p_pair_code      IN     currency_pair.pair_code%TYPE,
  p_side           IN     trade.side%TYPE,
  p_opened_at      IN     trade.opened_at%TYPE,
  p_stop_loss      IN     trade.stop_loss%TYPE,
  p_lots           IN OUT trade.lots%TYPE,
  p_trade_id       OUT    trade.trade_id%TYPE,
  p_take_profit    IN     trade.take_profit%TYPE DEFAULT NULL,
  p_strategy_name  IN     strategy.strategy_name%TYPE DEFAULT NULL
)
IS
  v_account_id       trade.account_id%TYPE;
  v_pair_id          trade.pair_id%TYPE;
  v_strategy_id      trade.strategy_id%TYPE;
  v_entry_price      trade.entry_price%TYPE;
  v_opened_at        trade.opened_at%TYPE := TRUNC(p_opened_at, 'HH24');   -- start of the hourly bar
  v_quote_side       bar_quote.side%TYPE;
  v_timeframe        timeframe.timeframe_code%TYPE := risk_pkg.c_timeframe;
  e_missing_value      EXCEPTION;
  e_wrong_take_profit  EXCEPTION;

  -- Writes the refusal in the audit log, then stops
  PROCEDURE refuse (p_error_code IN PLS_INTEGER, p_message IN VARCHAR2) IS
  BEGIN
    audit_pkg.log_denied('TRADE', 'INSERT', p_error_code, p_message);
    RAISE_APPLICATION_ERROR(p_error_code, p_message);
  END refuse;
BEGIN
  IF p_pair_code IS NULL OR p_side IS NULL OR p_opened_at IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- 1. Turn the codes into keys. Each lookup has its own block, so the message says exactly what is wrong.
  v_account_id := fn_get_account_id(p_account_code);
  BEGIN
    SELECT pair_id INTO v_pair_id FROM currency_pair WHERE pair_code = UPPER(p_pair_code);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20006, 'Pair ' || p_pair_code || ' does not exist.');
  END;
  IF p_strategy_name IS NOT NULL THEN
    BEGIN
      SELECT strategy_id INTO v_strategy_id FROM strategy WHERE strategy_name = p_strategy_name;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20007, 'Strategy ' || p_strategy_name || ' does not exist.');
    END;
  END IF;

  -- 2. The entry price comes from the database, never from the user: a BUY pays the ASK, a SELL receives the BID
  v_quote_side := CASE p_side WHEN 'BUY' THEN 'ASK' ELSE 'BID' END;
  BEGIN
    SELECT q.open_price INTO v_entry_price
      FROM price_bar b
      JOIN timeframe t ON t.timeframe_id = b.timeframe_id
      JOIN bar_quote q ON q.bar_id = b.bar_id
     WHERE b.pair_id = v_pair_id
       AND b.bar_datetime = v_opened_at
       AND t.timeframe_code = v_timeframe
       AND q.side = v_quote_side;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20012, 'Trade refused: the market was closed on ' || TO_CHAR(p_opened_at, 'Dy DD Mon YYYY HH24:MI') || '.');
  END;

  -- 3. No size given: use the largest safe one
  IF p_lots IS NULL AND p_stop_loss IS NOT NULL THEN
    p_lots := fn_calc_position_size(v_account_id, v_pair_id, v_entry_price, p_stop_loss);
  END IF;

  -- 4. The gatekeeper. If a rule is broken, the procedure stops here and nothing is saved.
  risk_pkg.check_new_trade(v_account_id, v_pair_id, p_side, p_lots, v_opened_at, v_entry_price, p_stop_loss);
  IF (p_side = 'BUY' AND p_take_profit <= v_entry_price) OR (p_side = 'SELL' AND p_take_profit >= v_entry_price) THEN
    RAISE e_wrong_take_profit;
  END IF;

  -- 5. Save it. The trigger TRG_TRADE_RULES checks the day and writes the audit log.
  INSERT INTO trade (account_id, pair_id, strategy_id, side, lots, opened_at, entry_price, stop_loss, take_profit)
  VALUES (v_account_id, v_pair_id, v_strategy_id, p_side, p_lots, v_opened_at, v_entry_price, p_stop_loss, p_take_profit)
  RETURNING trade_id INTO p_trade_id;
EXCEPTION
  WHEN e_missing_value THEN
    refuse(-20003, 'Pair, side and opening time are all required.');
  WHEN e_wrong_take_profit THEN
    refuse(-20017, 'Trade refused: the take-profit must be above the entry for a BUY and below it for a SELL.');
  WHEN OTHERS THEN
    -- -20001 to -20017 are our own rules. The day rule (-20030) is already logged by the trigger.
    IF SQLCODE BETWEEN -20017 AND -20001 THEN
      audit_pkg.log_denied('TRADE', 'INSERT', SQLCODE, SQLERRM);
    END IF;
    RAISE;
END pr_open_trade;
/

SHOW ERRORS PROCEDURE pr_open_trade

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PR_OPEN_TRADE';
