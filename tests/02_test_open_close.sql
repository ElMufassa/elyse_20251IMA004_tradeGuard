-- ============================================================
-- Script     : 02_test_open_close.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test RISK_PKG, PR_OPEN_TRADE and PR_CLOSE_TRADE, and prove that a failed transaction changes nothing
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the package and the two procedures. Everything is undone with ROLLBACK at the end, so it can be run again.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
COLUMN object_name FORMAT A26
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- Since Phase VI, changes are blocked on weekdays. The test uses a Saturday, so it works on every day.
EXEC audit_pkg.set_test_date(DATE '2026-12-19')

DECLARE
  c_noon         CONSTANT DATE := TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI');   -- Wednesday, ASK 1.08433, BID 1.08420
  c_two          CONSTANT DATE := TO_DATE('2020-04-29 14:00', 'YYYY-MM-DD HH24:MI');   -- BID 1.08636, ASK 1.08648
  c_saturday     CONSTANT DATE := TO_DATE('2020-04-25 12:00', 'YYYY-MM-DD HH24:MI');
  v_trade_buy    trade.trade_id%TYPE;
  v_trade_sell   trade.trade_id%TYPE;
  v_trade_fail   trade.trade_id%TYPE;
  v_ignored      trade.trade_id%TYPE;
  v_status       trade.trade_status%TYPE;
  v_balance      trading_account.current_balance%TYPE;
  v_pair         trade.pair_id%TYPE;
  v_rows_before  PLS_INTEGER;
  v_rows_after   PLS_INTEGER;
  v_sum_before   NUMBER;
  v_sum_after    NUMBER;
  v_pass         PLS_INTEGER := 0;
  v_fail         PLS_INTEGER := 0;

  PROCEDURE print_line(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := NVL(p_expected, 'NULL') = NVL(p_actual, 'NULL');
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_test, 58)
                         || RPAD(NVL(p_expected, 'NULL'), 22) || NVL(p_actual, 'NULL'));
  END print_line;

  -- tries to open a trade and compares the saved size, or the error number
  PROCEDURE try_open(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_trade_id OUT NUMBER,
                     p_account VARCHAR2, p_side VARCHAR2, p_when DATE, p_stop NUMBER, p_lots_in NUMBER DEFAULT NULL,
                     p_tp NUMBER DEFAULT NULL, p_strategy VARCHAR2 DEFAULT NULL, p_pair VARCHAR2 DEFAULT 'EURUSD') IS
    v_lots trade.lots%TYPE := p_lots_in;
  BEGIN
    pr_open_trade(p_account, p_pair, p_side, p_when, p_stop, v_lots, p_trade_id, p_tp, p_strategy);
    print_line(p_type, p_test, p_expected, TO_CHAR(v_lots, 'FM990.00') || ' lots');
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_open;

  -- tries to close a trade and compares "profit / new balance", or the error number
  PROCEDURE try_close(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_trade_id NUMBER, p_when DATE, p_price NUMBER DEFAULT NULL) IS
    v_profit trade.profit_usd%TYPE;
    v_bal    trading_account.current_balance%TYPE;
  BEGIN
    pr_close_trade(p_trade_id, p_when, v_profit, v_bal, p_price);
    print_line(p_type, p_test, p_expected, TO_CHAR(v_profit, 'FM999990.00') || ' / ' || TO_CHAR(v_bal, 'FM999990.00'));
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_close;
BEGIN
  SELECT pair_id INTO v_pair FROM currency_pair WHERE pair_code = 'EURUSD';
  SELECT COUNT(*) INTO v_rows_before FROM trade;
  SELECT SUM(current_balance) INTO v_sum_before FROM trading_account;

  DBMS_OUTPUT.PUT_LINE('RESULT ' || RPAD('TYPE', 8) || RPAD('TEST', 58) || RPAD('EXPECTED', 22) || 'ACTUAL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 117, '-'));

  -- A. Opening
  try_open('NORMAL',  'open: BUY, size calculated by the database', '0.52 lots', v_trade_buy, 'ACC-04', 'BUY', c_noon, 1.08133, p_tp => 1.08933, p_strategy => 'Trend following');
  try_open('NORMAL',  'open: SELL, size given by the user', '0.50 lots', v_trade_sell, 'ACC-07', 'SELL', c_noon, 1.08670, 0.5);
  try_open('EDGE',    'open: exactly the largest size allowed', '0.98 lots', v_ignored, 'ACC-07', 'SELL', c_noon, 1.08670, 0.98);
  try_open('INVALID', 'open: 0.01 lot above the largest size', 'ORA-20014', v_ignored, 'ACC-07', 'SELL', c_noon, 1.08670, 0.99);
  try_open('EDGE',    'open: account too small for a 400 pip stop', 'ORA-20016', v_ignored, 'ACC-05', 'BUY', c_noon, 1.04433);
  try_open('INVALID', 'open: no stop-loss', 'ORA-20011', v_ignored, 'ACC-04', 'BUY', c_noon, NULL, 0.1);
  try_open('INVALID', 'open: BUY with the stop-loss above the entry', 'ORA-20015', v_ignored, 'ACC-04', 'BUY', c_noon, 1.08733, 0.1);
  try_open('INVALID', 'open: take-profit on the wrong side', 'ORA-20017', v_ignored, 'ACC-04', 'BUY', c_noon, 1.08133, 0.1, 1.08);
  try_open('INVALID', 'open: on a Saturday', 'ORA-20012', v_ignored, 'ACC-04', 'BUY', c_saturday, 1.08133, 0.1);
  try_open('INVALID', 'open: suspended account ACC-08', 'ORA-20010', v_ignored, 'ACC-08', 'BUY', c_noon, 1.08133, 0.01);
  try_open('INVALID', 'open: account ACC-99 does not exist', 'ORA-20004', v_ignored, 'ACC-99', 'BUY', c_noon, 1.08133, 0.1);
  try_open('INVALID', 'open: pair XXXYYY does not exist', 'ORA-20006', v_ignored, 'ACC-04', 'BUY', c_noon, 1.08133, 0.1, p_pair => 'XXXYYY');
  try_open('INVALID', 'open: unknown strategy', 'ORA-20007', v_ignored, 'ACC-04', 'BUY', c_noon, 1.08133, 0.1, p_strategy => 'Guessing');
  try_open('INVALID', 'open: side HOLD', 'ORA-20002', v_ignored, 'ACC-04', 'HOLD', c_noon, 1.08133, 0.1);
  try_open('INVALID', 'open: no date', 'ORA-20003', v_ignored, 'ACC-04', 'BUY', NULL, 1.08133, 0.1);

  -- B. Daily loss limit: ACC-06 started the day with 7627.22 and may lose 4 % = 305.09 USD in one day
  INSERT INTO trade (account_id, pair_id, side, lots, opened_at, entry_price, stop_loss, trade_status, closed_at, exit_price, profit_usd)
  VALUES (fn_get_account_id('ACC-06'), v_pair, 'BUY', 0.1, TRUNC(c_noon), 1.09, 1.08, 'CLOSED', TRUNC(c_noon) + 8/24, 1.085, -305.08);
  print_line('NORMAL', 'risk_pkg.get_daily_loss: ACC-06', '305.08', TO_CHAR(risk_pkg.get_daily_loss(fn_get_account_id('ACC-06'), c_noon), 'FM999990.00'));
  try_open('EDGE',    'open: one cent below the daily loss limit', '0.05 lots', v_ignored, 'ACC-06', 'BUY', c_noon, 1.08133, 0.05);
  UPDATE trade SET profit_usd = -305.09 WHERE account_id = fn_get_account_id('ACC-06') AND profit_usd = -305.08;
  try_open('EDGE',    'open: daily loss limit reached', 'ORA-20013', v_ignored, 'ACC-06', 'BUY', c_noon, 1.08133, 0.05);
  print_line('NORMAL', 'risk_pkg.calc_risk_usd: 0.5 lot, 30 pips', '150.00', TO_CHAR(risk_pkg.calc_risk_usd(v_pair, 0.5, 1.1, 1.097), 'FM999990.00'));

  -- C. Closing
  try_close('INVALID', 'close: before it was opened', 'ORA-20022', v_trade_buy, c_noon - 1/24);
  try_close('INVALID', 'close: price that never existed in that hour', 'ORA-20023', v_trade_buy, c_two, 1.09);
  try_close('NORMAL',  'close: BUY, price rose 20.3 pips', '105.56 / 15950.66', v_trade_buy, c_two);
  try_close('NORMAL',  'close: SELL, price rose 22.8 pips', '-114.00 / 49301.32', v_trade_sell, c_two);
  try_close('INVALID', 'close: same trade a second time', 'ORA-20021', v_trade_buy, c_two);
  try_close('INVALID', 'close: trade 999999 does not exist', 'ORA-20020', 999999, c_two);
  try_close('INVALID', 'close: no date', 'ORA-20003', v_trade_buy, NULL);

  -- D. A transaction that fails part-way: the trade is updated first, then the balance update fails
  try_open('NORMAL',  'part-way: open a SELL on ACC-05', '0.10 lots', v_trade_fail, 'ACC-05', 'SELL', c_noon, 1.08720);
  UPDATE trading_account SET current_balance = 5 WHERE account_code = 'ACC-05';   -- the loss of 22.80 no longer fits
  try_close('INVALID', 'part-way: the balance update is refused', 'ORA-20024', v_trade_fail, c_two);
  SELECT trade_status INTO v_status FROM trade WHERE trade_id = v_trade_fail;
  SELECT current_balance INTO v_balance FROM trading_account WHERE account_code = 'ACC-05';
  print_line('PROOF', 'part-way: the first update was undone too', 'OPEN / 5.00', v_status || ' / ' || TO_CHAR(v_balance, 'FM999990.00'));

  -- E. Undo all the tests
  ROLLBACK;
  SELECT COUNT(*) INTO v_rows_after FROM trade;
  SELECT SUM(current_balance) INTO v_sum_after FROM trading_account;
  print_line('PROOF', 'after ROLLBACK: number of trades unchanged', TO_CHAR(v_rows_before), TO_CHAR(v_rows_after));
  print_line('PROOF', 'after ROLLBACK: total of all balances unchanged', TO_CHAR(v_sum_before), TO_CHAR(v_sum_after));

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 117, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- The messages a user sees
SET SERVEROUTPUT ON
DECLARE
  v_lots  trade.lots%TYPE := 5;
  v_id    trade.trade_id%TYPE;
BEGIN
  pr_open_trade('ACC-04', 'EURUSD', 'BUY', TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI'), 1.08133, v_lots, v_id);
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Example of a message: ' || SQLERRM);
    ROLLBACK;
END;
/

-- Back to the real date
EXEC audit_pkg.set_test_date(NULL)

-- Everything must be VALID
SELECT object_name, object_type, status FROM user_objects
 WHERE object_type IN ('PROCEDURE', 'PACKAGE', 'PACKAGE BODY') ORDER BY object_type, object_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
