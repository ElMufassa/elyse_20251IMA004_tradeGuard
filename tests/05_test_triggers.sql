-- ============================================================
-- Script     : 05_test_triggers.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test the day rule, the risk rules and the audit log on a weekday, a weekend and two holidays
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the triggers. All changes are undone with ROLLBACK. The rows of AUDIT_LOG stay: that is what we want to prove.
-- The dates are test dates, so the result is the same on every day of the week.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
COLUMN trigger_name FORMAT A26
COLUMN table_name FORMAT A16
COLUMN user_name FORMAT A12
COLUMN operation FORMAT A9
COLUMN action_time FORMAT A19
COLUMN reason FORMAT A110
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  c_noon           CONSTANT DATE := TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI');   -- entry price (ASK) 1.08433
  v_pair_id        trade.pair_id%TYPE;
  v_account_id     trade.account_id%TYPE;
  v_trade_id       trade.trade_id%TYPE;
  v_ignored        trade.trade_id%TYPE;
  v_start_id       audit_log.audit_id%TYPE;
  v_trades_before  PLS_INTEGER;
  v_count          PLS_INTEGER;
  v_pass           PLS_INTEGER := 0;
  v_fail           PLS_INTEGER := 0;

  PROCEDURE print_line(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := NVL(p_expected, 'NULL') = NVL(p_actual, 'NULL');
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_test, 62)
                         || RPAD(NVL(p_expected, 'NULL'), 14) || NVL(p_actual, 'NULL'));
  END print_line;

  -- runs one fixed statement and compares the number of rows, or the error number
  PROCEDURE try_sql(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    print_line(p_type, p_test, p_expected, SQL%ROWCOUNT || ' row(s)');
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_sql;

  -- inserts one or two trades directly, without PR_OPEN_TRADE
  PROCEDURE try_insert(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_stop NUMBER, p_lots_1 NUMBER, p_lots_2 NUMBER DEFAULT NULL) IS
  BEGIN
    INSERT INTO trade (account_id, pair_id, side, lots, opened_at, entry_price, stop_loss)
    SELECT v_account_id, v_pair_id, 'BUY', s.lots, c_noon, 1.08433, p_stop
      FROM (SELECT p_lots_1 AS lots FROM dual UNION ALL SELECT p_lots_2 FROM dual) s
     WHERE s.lots IS NOT NULL;
    print_line(p_type, p_test, p_expected, SQL%ROWCOUNT || ' row(s)');
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_insert;

  PROCEDURE try_update_lots(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_lots NUMBER) IS
  BEGIN
    UPDATE trade SET lots = p_lots WHERE trade_id = v_trade_id;
    print_line(p_type, p_test, p_expected, SQL%ROWCOUNT || ' row(s)');
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_update_lots;

  PROCEDURE try_open(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_lots_in NUMBER, p_new_id OUT NUMBER) IS
    v_lots trade.lots%TYPE := p_lots_in;
  BEGIN
    pr_open_trade('ACC-04', 'EURUSD', 'BUY', c_noon, 1.08133, v_lots, p_new_id);
    print_line(p_type, p_test, p_expected, TO_CHAR(v_lots, 'FM990.00') || ' lots');
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_open;
BEGIN
  SELECT pair_id INTO v_pair_id FROM currency_pair WHERE pair_code = 'EURUSD';
  v_account_id := fn_get_account_id('ACC-04');
  SELECT COUNT(*) INTO v_trades_before FROM trade;
  SELECT NVL(MAX(audit_id), 0) INTO v_start_id FROM audit_log;

  DBMS_OUTPUT.PUT_LINE('RESULT ' || RPAD('TYPE', 8) || RPAD('TEST', 62) || RPAD('EXPECTED', 14) || 'ACTUAL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 110, '-'));

  -- A. A weekday: everything is refused, on every protected table
  audit_pkg.set_test_date(DATE '2026-12-17');
  try_sql('WEEKDAY', 'Thursday: INSERT on TRADER', 'ORA-20030', q'[INSERT INTO trader (alias) VALUES ('T-TEST')]');
  try_sql('WEEKDAY', 'Thursday: UPDATE on TRADER', 'ORA-20030', q'[UPDATE trader SET experience_level = 'ADVANCED' WHERE alias = 'T-ECHO']');
  try_sql('WEEKDAY', 'Thursday: DELETE on TRADER', 'ORA-20030', q'[DELETE FROM trader WHERE alias = 'T-ECHO']');
  try_insert('WEEKDAY', 'Thursday: INSERT on TRADE', 'ORA-20030', 1.08133, 0.1);
  try_sql('WEEKDAY', 'Thursday: UPDATE on TRADE', 'ORA-20030', 'UPDATE trade SET lots = lots');
  try_sql('WEEKDAY', 'Thursday: DELETE on TRADE', 'ORA-20030', 'DELETE FROM trade');
  try_sql('WEEKDAY', 'Thursday: UPDATE on TRADING_ACCOUNT', 'ORA-20030', 'UPDATE trading_account SET current_balance = current_balance + 1000');
  try_sql('WEEKDAY', 'Thursday: UPDATE on RISK_RULE', 'ORA-20030', 'UPDATE risk_rule SET max_daily_loss_pct = 50');
  try_sql('WEEKDAY', 'Thursday: UPDATE on STRATEGY', 'ORA-20030', 'UPDATE strategy SET description = strategy_name');
  try_sql('WEEKDAY', 'Thursday: UPDATE on PAIR_SPEC', 'ORA-20030', 'UPDATE pair_spec SET contract_size = 1');
  try_open('WEEKDAY', 'Thursday: PR_OPEN_TRADE with a correct trade', 'ORA-20030', 0.1, v_ignored);

  -- B. A weekend: changes are allowed, but the risk rules still work
  audit_pkg.set_test_date(DATE '2026-12-19');
  try_sql('WEEKEND', 'Saturday: INSERT on TRADER', '1 row(s)', q'[INSERT INTO trader (alias) VALUES ('T-TEST')]');
  try_sql('WEEKEND', 'Saturday: UPDATE on TRADER', '1 row(s)', q'[UPDATE trader SET experience_level = 'ADVANCED' WHERE alias = 'T-TEST']');
  try_sql('WEEKEND', 'Saturday: DELETE on TRADER', '1 row(s)', q'[DELETE FROM trader WHERE alias = 'T-TEST']');
  try_open('WEEKEND', 'Saturday: PR_OPEN_TRADE with the largest safe size', '0.52 lots', NULL, v_trade_id);
  try_open('RISK',    'Saturday: PR_OPEN_TRADE with 5 lots', 'ORA-20014', 5, v_ignored);
  try_insert('WEEKEND', 'Saturday: direct INSERT of two good trades', '2 row(s)', 1.08133, 0.1, 0.1);
  try_insert('RISK',    'Saturday: direct INSERT, the second trade is too large', 'ORA-20014', 1.08133, 0.1, 5);
  try_insert('RISK',    'Saturday: direct INSERT without a stop-loss', 'ORA-20011', NULL, 0.1);
  try_update_lots('WEEKEND', 'Saturday: UPDATE an open trade to a smaller size', '1 row(s)', 0.1);
  try_update_lots('RISK',    'Saturday: UPDATE an open trade to 5 lots', 'ORA-20014', 5);

  -- C. Public holidays
  audit_pkg.set_test_date(DATE '2026-12-26');
  try_sql('HOLIDAY', 'Boxing Day, a Saturday: INSERT on TRADER', 'ORA-20030', q'[INSERT INTO trader (alias) VALUES ('T-TEST')]');
  audit_pkg.set_test_date(DATE '2027-01-01');
  try_sql('HOLIDAY', 'New Year''s Day, a Friday: INSERT on TRADER', 'ORA-20030', q'[INSERT INTO trader (alias) VALUES ('T-TEST')]');

  -- D. Undo the changes. The audit log must still have every attempt.
  ROLLBACK;
  SELECT COUNT(*) INTO v_count FROM trade;
  print_line('PROOF', 'after ROLLBACK: number of trades unchanged', TO_CHAR(v_trades_before), TO_CHAR(v_count));
  SELECT COUNT(*) INTO v_count FROM audit_log WHERE audit_id > v_start_id AND operation <> 'SET DATE' AND result = 'DENIED';
  print_line('PROOF', 'after ROLLBACK: denied attempts in the log', '17', TO_CHAR(v_count));
  SELECT COUNT(*) INTO v_count FROM audit_log WHERE audit_id > v_start_id AND operation <> 'SET DATE' AND result = 'ALLOWED';
  print_line('PROOF', 'after ROLLBACK: allowed attempts in the log', '6', TO_CHAR(v_count));
  SELECT COUNT(*) INTO v_count FROM audit_log WHERE audit_id > v_start_id AND user_name <> USER;
  print_line('PROOF', 'log rows with a wrong user name', '0', TO_CHAR(v_count));
  SELECT COUNT(*) INTO v_count FROM audit_log WHERE audit_id > v_start_id AND result = 'DENIED' AND error_code IS NULL;
  print_line('PROOF', 'denied rows without an error code', '0', TO_CHAR(v_count));

  -- E. Back to the real date: the result depends on today
  audit_pkg.set_test_date(NULL);
  try_sql('TODAY', 'the real date: INSERT on TRADER', CASE WHEN fn_get_block_reason IS NULL THEN '1 row(s)' ELSE 'ORA-20030' END,
          q'[INSERT INTO trader (alias) VALUES ('T-TEST')]');
  ROLLBACK;

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 110, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- The message a user sees, on the real date
BEGIN
  INSERT INTO trader (alias) VALUES ('T-TEST');
  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('Today changes are allowed.');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Example of a message: ' || SQLERRM);
END;
/

-- 6 triggers, all ENABLED
SELECT trigger_name, table_name, trigger_type, status FROM user_triggers WHERE trigger_name LIKE 'TRG%' ORDER BY trigger_name;

-- The last attempts in the audit log, newest first
SELECT audit_id, user_name, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time, table_name, operation, result, record_id, error_code, reason
  FROM audit_log ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
