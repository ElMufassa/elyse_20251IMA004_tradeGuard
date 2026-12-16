-- ============================================================
-- Script     : 03_pr_monthly_report.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Print the trades and the result of one account for one month
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Explicit cursor: the report needs every trade, one after the other, to print a line and follow the balance.
-- Parameters: p_month can be any day of the month. p_trade_count and p_net_profit are OUT.
-- Errors    : ORA-20003 value missing, ORA-20004 account not found

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PROCEDURE pr_monthly_report (
  p_account_code  IN  trading_account.account_code%TYPE,
  p_month         IN  DATE,
  p_trade_count   OUT PLS_INTEGER,
  p_net_profit    OUT NUMBER
)
IS
  CURSOR cur_trades (p_account_id trade.account_id%TYPE, p_from DATE, p_to DATE) IS
    SELECT tr.trade_id, tr.closed_at, tr.side, tr.lots, tr.profit_usd,
           fn_calc_pips(tr.pair_id, tr.side, tr.entry_price, tr.exit_price) AS pips,
           NVL(s.strategy_name, '(not recorded)') AS strategy_name
      FROM trade tr
      LEFT JOIN strategy s ON s.strategy_id = tr.strategy_id
     WHERE tr.account_id = p_account_id
       AND tr.closed_at >= p_from AND tr.closed_at < p_to
     ORDER BY tr.closed_at, tr.trade_id;

  r_trade          cur_trades%ROWTYPE;
  v_account_id     trade.account_id%TYPE;
  v_from           DATE := TRUNC(p_month, 'MM');
  v_wins           PLS_INTEGER := 0;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_month IS NULL THEN
    RAISE e_missing_value;
  END IF;
  v_account_id  := fn_get_account_id(p_account_code);
  p_trade_count := 0;
  p_net_profit  := 0;

  DBMS_OUTPUT.PUT_LINE('Report of ' || UPPER(TRIM(p_account_code)) || ' for ' || TO_CHAR(v_from, 'YYYY-MM'));
  OPEN cur_trades(v_account_id, v_from, ADD_MONTHS(v_from, 1));
  LOOP
    FETCH cur_trades INTO r_trade;
    EXIT WHEN cur_trades%NOTFOUND;
    p_trade_count := p_trade_count + 1;
    p_net_profit  := p_net_profit + r_trade.profit_usd;
    IF r_trade.profit_usd > 0 THEN
      v_wins := v_wins + 1;
    END IF;
    DBMS_OUTPUT.PUT_LINE('  ' || TO_CHAR(r_trade.closed_at, 'YYYY-MM-DD HH24:MI') || '  ' || RPAD(r_trade.side, 5)
                         || LPAD(TO_CHAR(r_trade.lots, 'FM990.00'), 6) || ' lots' || LPAD(TO_CHAR(r_trade.pips, 'FM9990.0'), 8) || ' pips'
                         || LPAD(TO_CHAR(r_trade.profit_usd, 'FM999990.00'), 11) || ' USD  ' || r_trade.strategy_name);
  END LOOP;
  CLOSE cur_trades;

  IF p_trade_count = 0 THEN
    DBMS_OUTPUT.PUT_LINE('  No trade was closed in this month.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('  Total: ' || p_trade_count || ' trades, ' || v_wins || ' won, net result '
                         || TO_CHAR(p_net_profit, 'FM999990.00') || ' USD');
  END IF;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give a date inside the month you want.');
  WHEN OTHERS THEN
    IF cur_trades%ISOPEN THEN
      CLOSE cur_trades;      -- never leave a cursor open after an error
    END IF;
    RAISE;                   -- the original message still reaches the user
END pr_monthly_report;
/

SHOW ERRORS PROCEDURE pr_monthly_report

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PR_MONTHLY_REPORT';
