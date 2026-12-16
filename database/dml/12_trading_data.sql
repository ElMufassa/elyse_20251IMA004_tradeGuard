-- ============================================================
-- Script     : 12_trading_data.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Load the trading reference data and generate demonstration trades from the real price bars
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5, after 11_trading_tables.sql.
-- If trades already exist the script stops and changes nothing.
--
-- THE TRADES ARE GENERATED, NOT REAL. No real person's trading history is used. How each trade is made:
--   1. Prices come from the real EUR/USD hourly bars from 2018-01-01 to 2020-04-29.
--   2. The direction is decided only from bars BEFORE the entry, so the script never looks into the future:
--        Trend following  : BUY if the price rose over the last 24 bars, otherwise SELL
--        Mean reversion   : the opposite
--        Weekly momentum  : BUY if the price rose over the last 120 bars, otherwise SELL
--      Every 10th trade has no strategy recorded (direction as in trend following).
--   3. Entry is the open of the bar: ASK for a BUY, BID for a SELL.
--   4. The size is calculated so that the loss at the stop is never above the account's limit.
--   5. The next 48 bars decide the exit: stop-loss, take-profit, or the close of the 48th bar.
--      If one bar touches both levels, the loss is taken. If the price jumps over a level, the bar's open is used.
-- There is no random number, so the result is the same every time.

SET ECHO ON
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET PAGESIZE 100
COLUMN account_code FORMAT A12
COLUMN alias FORMAT A10
COLUMN account_status FORMAT A14
COLUMN check_name FORMAT A58
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  c_step       CONSTANT PLS_INTEGER := 280;   -- bars between two trades of one account
  c_trades     CONSTANT PLS_INTEGER := 50;    -- trades per account
  c_max_hold   CONSTANT PLS_INTEGER := 48;    -- a trade is closed after 48 bars at the latest
  c_first_bar  CONSTANT PLS_INTEGER := 130;   -- leaves enough earlier bars for the 120-bar rule

  CURSOR cur_bars IS
    SELECT bar_datetime, bid_open, bid_high, bid_low, bid_close, ask_open, ask_high, ask_low, ask_close
      FROM vw_price_bar_report
     WHERE pair_code = 'EURUSD' AND timeframe_code = 'H1' AND bar_datetime >= DATE '2018-01-01'
     ORDER BY bar_datetime;
  TYPE t_bars IS TABLE OF cur_bars%ROWTYPE INDEX BY PLS_INTEGER;
  v_bars       t_bars;

  v_existing   PLS_INTEGER;
  v_pair_id    currency_pair.pair_id%TYPE;
  v_pip        pair_spec.pip_size%TYPE;
  v_contract   pair_spec.contract_size%TYPE;
  v_trend      strategy.strategy_id%TYPE;
  v_reversion  strategy.strategy_id%TYPE;
  v_momentum   strategy.strategy_id%TYPE;

  v_balance    trading_account.current_balance%TYPE;
  v_strategy   trade.strategy_id%TYPE;
  v_side       trade.side%TYPE;
  v_lots       trade.lots%TYPE;
  v_entry      trade.entry_price%TYPE;
  v_stop       trade.stop_loss%TYPE;
  v_target     trade.take_profit%TYPE;
  v_exit       trade.exit_price%TYPE;
  v_profit     trade.profit_usd%TYPE;
  v_rule       PLS_INTEGER;
  v_stop_pips  PLS_INTEGER;
  v_tp_pips    PLS_INTEGER;
  v_risk_pct   NUMBER;
  v_rose       BOOLEAN;
  v_acc        PLS_INTEGER := 0;
  v_i          PLS_INTEGER;
  v_x          PLS_INTEGER;
  v_last       PLS_INTEGER;
  v_count      PLS_INTEGER := 0;

  PROCEDURE add_account(p_alias VARCHAR2, p_code VARCHAR2, p_balance NUMBER, p_status VARCHAR2, p_risk NUMBER, p_daily NUMBER) IS
    v_id trading_account.account_id%TYPE;
  BEGIN
    INSERT INTO trading_account (trader_id, account_code, opening_balance, current_balance, account_status, opened_on)
    SELECT trader_id, p_code, p_balance, p_balance, p_status, DATE '2018-01-01' FROM trader WHERE alias = p_alias;
    SELECT account_id INTO v_id FROM trading_account WHERE account_code = p_code;
    INSERT INTO risk_rule (account_id, max_risk_pct, max_daily_loss_pct) VALUES (v_id, p_risk, p_daily);
  END add_account;
BEGIN
  SELECT COUNT(*) INTO v_existing FROM trading_account;
  IF v_existing > 0 THEN
    RAISE_APPLICATION_ERROR(-20100, 'Trading data already exists. Nothing was changed.');
  END IF;

  -- A. Reference data
  SELECT pair_id INTO v_pair_id FROM currency_pair WHERE pair_code = 'EURUSD';
  INSERT INTO pair_spec (pair_id, pip_size, contract_size) VALUES (v_pair_id, 0.0001, 100000);
  SELECT pip_size, contract_size INTO v_pip, v_contract FROM pair_spec WHERE pair_id = v_pair_id;

  INSERT INTO strategy (strategy_name, description) VALUES ('Trend following', 'Trade in the direction of the last 24 hourly bars') RETURNING strategy_id INTO v_trend;
  INSERT INTO strategy (strategy_name, description) VALUES ('Mean reversion', 'Trade against the direction of the last 24 hourly bars') RETURNING strategy_id INTO v_reversion;
  INSERT INTO strategy (strategy_name, description) VALUES ('Weekly momentum', 'Trade in the direction of the last 120 hourly bars') RETURNING strategy_id INTO v_momentum;

  INSERT INTO trader (alias, experience_level) VALUES ('T-ALPHA', 'ADVANCED');
  INSERT INTO trader (alias, experience_level) VALUES ('T-BRAVO', 'INTERMEDIATE');
  INSERT INTO trader (alias, experience_level) VALUES ('T-CHARLIE', 'BEGINNER');
  INSERT INTO trader (alias, experience_level) VALUES ('T-DELTA', 'INTERMEDIATE');
  INSERT INTO trader (alias, experience_level) VALUES ('T-ECHO', 'BEGINNER');

  --          trader       account   balance  status      max risk %  max daily loss %
  add_account('T-ALPHA',   'ACC-01', 10000,  'ACTIVE',    1,          3);
  add_account('T-ALPHA',   'ACC-02', 25000,  'ACTIVE',    0.5,        2);
  add_account('T-BRAVO',   'ACC-03',  5000,  'ACTIVE',    2,          5);
  add_account('T-BRAVO',   'ACC-04', 15000,  'ACTIVE',    1,          3);
  add_account('T-CHARLIE', 'ACC-05',  2000,  'ACTIVE',    2,          6);
  add_account('T-DELTA',   'ACC-06',  8000,  'ACTIVE',    1.5,        4);
  add_account('T-DELTA',   'ACC-07', 50000,  'ACTIVE',    0.5,        2);
  add_account('T-ECHO',    'ACC-08',  3000,  'SUSPENDED', 2,          5);

  -- B. Read all bars into memory once (much faster than one query per bar)
  OPEN cur_bars;
  FETCH cur_bars BULK COLLECT INTO v_bars;
  CLOSE cur_bars;

  -- C. Generate the trades, account by account, in time order
  FOR r_acc IN (SELECT a.account_id, a.opening_balance, r.max_risk_pct
                  FROM trading_account a JOIN risk_rule r ON r.account_id = a.account_id
                 ORDER BY a.account_code) LOOP
    v_acc     := v_acc + 1;
    v_balance := r_acc.opening_balance;

    FOR k IN 1 .. c_trades + 1 LOOP
      -- accounts 1 to 3 get one extra trade at the very end of the data, so that some trades are still open
      EXIT WHEN k > c_trades AND v_acc > 3;
      IF k <= c_trades THEN
        v_i := c_first_bar + (v_acc - 1) * 30 + (k - 1) * c_step;
      ELSE
        v_i := v_bars.COUNT - 3 * v_acc;
      END IF;

      -- strategy and direction
      v_rule := MOD(k + v_acc, 3);
      IF v_rule = 2 THEN
        v_rose := v_bars(v_i - 1).bid_close > v_bars(v_i - 121).bid_close;
      ELSE
        v_rose := v_bars(v_i - 1).bid_close > v_bars(v_i - 25).bid_close;
      END IF;
      IF MOD(k, 10) = 0 THEN
        v_rule := 0;
        v_rose := v_bars(v_i - 1).bid_close > v_bars(v_i - 25).bid_close;
      END IF;
      IF v_rule = 0 THEN
        v_strategy := v_trend;     v_stop_pips := 30; v_tp_pips := 45;
      ELSIF v_rule = 1 THEN
        v_strategy := v_reversion; v_stop_pips := 25; v_tp_pips := 25; v_rose := NOT v_rose;
      ELSE
        v_strategy := v_momentum;  v_stop_pips := 40; v_tp_pips := 80;
      END IF;
      IF MOD(k, 10) = 0 THEN
        v_strategy := NULL;
      END IF;

      -- entry, stop-loss and take-profit
      IF v_rose THEN
        v_side := 'BUY';  v_entry := v_bars(v_i).ask_open;
        v_stop := v_entry - v_stop_pips * v_pip;  v_target := v_entry + v_tp_pips * v_pip;
      ELSE
        v_side := 'SELL'; v_entry := v_bars(v_i).bid_open;
        v_stop := v_entry + v_stop_pips * v_pip;  v_target := v_entry - v_tp_pips * v_pip;
      END IF;

      -- size: odd trades use the full risk limit, even trades use half of it
      v_risk_pct := r_acc.max_risk_pct * CASE WHEN MOD(k, 2) = 1 THEN 1 ELSE 0.5 END;
      v_lots     := GREATEST(TRUNC(v_balance * v_risk_pct / 100 / (v_stop_pips * v_pip * v_contract), 2), 0.01);

      -- follow the real prices until the trade ends
      v_exit := NULL;
      v_last := LEAST(v_i + c_max_hold - 1, v_bars.COUNT);
      FOR j IN v_i .. v_last LOOP
        v_x := j;
        IF v_side = 'BUY' THEN
          IF    v_bars(j).bid_low  <= v_stop   THEN v_exit := LEAST(v_bars(j).bid_open, v_stop);
          ELSIF v_bars(j).bid_high >= v_target THEN v_exit := GREATEST(v_bars(j).bid_open, v_target);
          END IF;
        ELSE
          IF    v_bars(j).ask_high >= v_stop   THEN v_exit := GREATEST(v_bars(j).ask_open, v_stop);
          ELSIF v_bars(j).ask_low  <= v_target THEN v_exit := LEAST(v_bars(j).ask_open, v_target);
          END IF;
        END IF;
        EXIT WHEN v_exit IS NOT NULL;
      END LOOP;
      IF v_exit IS NULL AND v_last = v_i + c_max_hold - 1 THEN
        v_exit := CASE v_side WHEN 'BUY' THEN v_bars(v_last).bid_close ELSE v_bars(v_last).ask_close END;
      END IF;

      IF v_exit IS NULL THEN
        -- the data ended before the trade did: it is still open
        INSERT INTO trade (account_id, pair_id, strategy_id, side, lots, opened_at, entry_price, stop_loss, take_profit)
        VALUES (r_acc.account_id, v_pair_id, v_strategy, v_side, v_lots, v_bars(v_i).bar_datetime, v_entry, v_stop, v_target);
      ELSE
        v_profit  := ROUND((v_exit - v_entry) * CASE v_side WHEN 'BUY' THEN 1 ELSE -1 END * v_lots * v_contract, 2);
        v_balance := v_balance + v_profit;
        INSERT INTO trade (account_id, pair_id, strategy_id, side, lots, opened_at, entry_price, stop_loss, take_profit,
                           trade_status, closed_at, exit_price, profit_usd)
        VALUES (r_acc.account_id, v_pair_id, v_strategy, v_side, v_lots, v_bars(v_i).bar_datetime, v_entry, v_stop, v_target,
                'CLOSED', v_bars(v_x).bar_datetime, v_exit, v_profit);
      END IF;
      v_count := v_count + 1;
    END LOOP;

    UPDATE trading_account SET current_balance = v_balance WHERE account_id = r_acc.account_id;
  END LOOP;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Bars read: ' || v_bars.COUNT || ', trades created: ' || v_count);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;   -- all or nothing
    RAISE;
END;
/

-- 1. Result per account
SELECT t.alias, a.account_code, a.account_status, a.opening_balance, a.current_balance,
       COUNT(*) AS trades,
       COUNT(CASE WHEN tr.trade_status = 'OPEN' THEN 1 END) AS open_trades,
       COUNT(CASE WHEN tr.profit_usd > 0 THEN 1 END) AS wins
  FROM trading_account a
  JOIN trader t ON t.trader_id = a.trader_id
  JOIN trade tr ON tr.account_id = a.account_id
 GROUP BY t.alias, a.account_code, a.account_status, a.opening_balance, a.current_balance
 ORDER BY a.account_code;

-- 2. Checks (all must be 0)
SELECT 'accounts whose balance is not opening + profits' AS check_name, COUNT(*) AS bad_rows
  FROM trading_account a
 WHERE a.current_balance <> a.opening_balance + (SELECT NVL(SUM(tr.profit_usd), 0) FROM trade tr WHERE tr.account_id = a.account_id)
UNION ALL
SELECT 'trades not opened at a real bar price', COUNT(*)
  FROM trade tr
 WHERE NOT EXISTS (SELECT 1 FROM vw_price_bar_report b
                    WHERE b.bar_datetime = tr.opened_at
                      AND tr.entry_price = CASE tr.side WHEN 'BUY' THEN b.ask_open ELSE b.bid_open END)
UNION ALL
SELECT 'closed trades whose exit is outside the bar of the exit', COUNT(*)
  FROM trade tr JOIN vw_price_bar_report b ON b.bar_datetime = tr.closed_at
 WHERE tr.exit_price NOT BETWEEN CASE tr.side WHEN 'BUY' THEN b.bid_low ELSE b.ask_low END
                             AND CASE tr.side WHEN 'BUY' THEN b.bid_high ELSE b.ask_high END
UNION ALL
SELECT 'accounts without exactly one risk rule', COUNT(*)
  FROM trading_account a WHERE NOT EXISTS (SELECT 1 FROM risk_rule r WHERE r.account_id = a.account_id);

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
