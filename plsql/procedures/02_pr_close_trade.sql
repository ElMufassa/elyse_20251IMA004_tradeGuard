-- ============================================================
-- Script     : 02_pr_close_trade.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Close a trade at the real market price and update the account balance, as one unit
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Parameters: p_exit_price is optional. Give it when the stop-loss or take-profit was hit inside the hour.
--             It must lie between the real low and high of that bar, so a false price is refused.
--             p_profit_usd and p_new_balance are OUT.
-- COMMIT    : not here, the calling program decides. If one of the two updates fails, both are undone (SAVEPOINT).
-- Errors    : ORA-20003 value missing, ORA-20012 market closed, ORA-20020 trade not found, ORA-20021 already closed,
--             ORA-20022 closed before opened, ORA-20023 price outside the bar, ORA-20024 loss larger than the balance

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PROCEDURE pr_close_trade (
  p_trade_id     IN  trade.trade_id%TYPE,
  p_closed_at    IN  trade.closed_at%TYPE,
  p_profit_usd   OUT trade.profit_usd%TYPE,
  p_new_balance  OUT trading_account.current_balance%TYPE,
  p_exit_price   IN  trade.exit_price%TYPE DEFAULT NULL
)
IS
  r_trade            trade%ROWTYPE;
  v_closed_at        trade.closed_at%TYPE := TRUNC(p_closed_at, 'HH24');
  v_quote_side       bar_quote.side%TYPE;
  v_timeframe        timeframe.timeframe_code%TYPE := risk_pkg.c_timeframe;
  v_open             bar_quote.open_price%TYPE;
  v_low              bar_quote.low_price%TYPE;
  v_high             bar_quote.high_price%TYPE;
  v_exit_price       trade.exit_price%TYPE;
  v_pip_size         pair_spec.pip_size%TYPE;
  v_contract_size    pair_spec.contract_size%TYPE;
  e_missing_value    EXCEPTION;
  e_already_closed   EXCEPTION;
  e_before_open      EXCEPTION;
  e_price_outside    EXCEPTION;
  e_check_violated   EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
BEGIN
  IF p_trade_id IS NULL OR p_closed_at IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- 1. Read the trade. FOR UPDATE locks it, so two people cannot close the same trade at the same moment.
  BEGIN
    SELECT * INTO r_trade FROM trade WHERE trade_id = p_trade_id FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20020, 'Trade ' || p_trade_id || ' does not exist.');
  END;
  IF r_trade.trade_status = 'CLOSED' THEN
    RAISE e_already_closed;
  END IF;
  IF v_closed_at < r_trade.opened_at THEN
    RAISE e_before_open;
  END IF;

  -- 2. Read the real prices. Closing is the opposite of opening: a BUY is sold at the BID, a SELL is bought back at the ASK.
  v_quote_side := CASE r_trade.side WHEN 'BUY' THEN 'BID' ELSE 'ASK' END;
  BEGIN
    SELECT q.open_price, q.low_price, q.high_price INTO v_open, v_low, v_high
      FROM price_bar b
      JOIN timeframe t ON t.timeframe_id = b.timeframe_id
      JOIN bar_quote q ON q.bar_id = b.bar_id
     WHERE b.pair_id = r_trade.pair_id
       AND b.bar_datetime = v_closed_at
       AND t.timeframe_code = v_timeframe
       AND q.side = v_quote_side;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20012, 'The market was closed on ' || TO_CHAR(p_closed_at, 'Dy DD Mon YYYY HH24:MI') || '.');
  END;
  v_exit_price := NVL(p_exit_price, v_open);
  IF v_exit_price NOT BETWEEN v_low AND v_high THEN
    RAISE e_price_outside;
  END IF;

  -- 3. Profit = pips x value of one pip
  SELECT pip_size, contract_size INTO v_pip_size, v_contract_size FROM pair_spec WHERE pair_id = r_trade.pair_id;
  p_profit_usd := ROUND(fn_calc_pips(r_trade.pair_id, r_trade.side, r_trade.entry_price, v_exit_price)
                        * v_pip_size * r_trade.lots * v_contract_size, 2);

  -- 4. Two updates, one unit: a closed trade without its money in the balance must never exist
  SAVEPOINT before_close;
  BEGIN
    UPDATE trade
       SET trade_status = 'CLOSED', closed_at = v_closed_at, exit_price = v_exit_price, profit_usd = p_profit_usd
     WHERE trade_id = p_trade_id;

    UPDATE trading_account
       SET current_balance = current_balance + p_profit_usd
     WHERE account_id = r_trade.account_id
    RETURNING current_balance INTO p_new_balance;
  EXCEPTION
    WHEN e_check_violated THEN
      ROLLBACK TO SAVEPOINT before_close;
      RAISE_APPLICATION_ERROR(-20024, 'The loss is larger than the balance of the account. Nothing was saved.');
    WHEN OTHERS THEN
      ROLLBACK TO SAVEPOINT before_close;
      RAISE;
  END;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Trade number and closing time are both required.');
  WHEN e_already_closed THEN
    RAISE_APPLICATION_ERROR(-20021, 'Trade ' || p_trade_id || ' is already closed.');
  WHEN e_before_open THEN
    RAISE_APPLICATION_ERROR(-20022, 'A trade cannot be closed before it was opened.');
  WHEN e_price_outside THEN
    RAISE_APPLICATION_ERROR(-20023, 'The exit price must be between ' || TO_CHAR(v_low, 'FM990.00000') || ' and '
                                    || TO_CHAR(v_high, 'FM990.00000') || ', the real prices of that hour.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001, 'Pair ' || r_trade.pair_id || ' has no data in PAIR_SPEC.');
END pr_close_trade;
/

SHOW ERRORS PROCEDURE pr_close_trade

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PR_CLOSE_TRADE';
