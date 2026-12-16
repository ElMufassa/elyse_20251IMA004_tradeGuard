-- ============================================================
-- Script     : 01_test_functions.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test the five functions with normal, edge-case and invalid inputs: expected against actual
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the five function scripts and before any new trade is saved (the expected sizes use today's balances).
-- The only insert is undone with ROLLBACK, so no data is changed.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
COLUMN object_name FORMAT A26
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  v_pair   currency_pair.pair_id%TYPE;
  v_acc01  trading_account.account_id%TYPE;
  v_acc03  trading_account.account_id%TYPE;
  v_acc05  trading_account.account_id%TYPE;
  v_acc07  trading_account.account_id%TYPE;
  v_new    trading_account.account_id%TYPE;
  v_pass   PLS_INTEGER := 0;
  v_fail   PLS_INTEGER := 0;

  PROCEDURE print_line(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := NVL(p_expected, 'NULL') = NVL(p_actual, 'NULL');
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_test, 62)
                         || RPAD(NVL(p_expected, 'NULL'), 12) || NVL(p_actual, 'NULL'));
  END print_line;

  PROCEDURE check_number(p_type VARCHAR2, p_test VARCHAR2, p_expected NUMBER, p_actual NUMBER) IS
  BEGIN
    print_line(p_type, p_test, TO_CHAR(p_expected, 'FM999990.00'), TO_CHAR(p_actual, 'FM999990.00'));
  END check_number;

  -- runs a call that must fail, and compares the error number
  PROCEDURE check_error(p_test VARCHAR2, p_call VARCHAR2, p_code PLS_INTEGER) IS
    v_result VARCHAR2(100);
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN :result := ' || p_call || '; END;' USING OUT v_result;
    print_line('INVALID', p_test, 'ORA' || p_code, 'no error');
  EXCEPTION
    WHEN OTHERS THEN
      print_line('INVALID', p_test, 'ORA' || p_code, 'ORA' || SQLCODE);
  END check_error;
BEGIN
  SELECT pair_id INTO v_pair FROM currency_pair WHERE pair_code = 'EURUSD';
  SELECT account_id INTO v_acc01 FROM trading_account WHERE account_code = 'ACC-01';
  SELECT account_id INTO v_acc03 FROM trading_account WHERE account_code = 'ACC-03';
  SELECT account_id INTO v_acc05 FROM trading_account WHERE account_code = 'ACC-05';
  SELECT account_id INTO v_acc07 FROM trading_account WHERE account_code = 'ACC-07';

  DBMS_OUTPUT.PUT_LINE(RPAD('RESULT', 6) || ' ' || RPAD('TYPE', 8) || RPAD('TEST', 62) || RPAD('EXPECTED', 12) || 'ACTUAL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 105, '-'));

  -- 1. fn_get_account_id
  check_number('NORMAL', 'get_account_id: ACC-01', v_acc01, fn_get_account_id('ACC-01'));
  check_number('EDGE',   'get_account_id: small letters and spaces', v_acc01, fn_get_account_id(' acc-01 '));
  check_error('get_account_id: ACC-99 does not exist', 'fn_get_account_id(''ACC-99'')', -20004);
  check_error('get_account_id: no code given', 'fn_get_account_id(NULL)', -20003);

  -- 2. fn_calc_pips
  check_number('NORMAL', 'calc_pips: BUY 1.10000 to 1.10300', 30, fn_calc_pips(v_pair, 'BUY', 1.1, 1.103));
  check_number('NORMAL', 'calc_pips: SELL with the same prices loses', -30, fn_calc_pips(v_pair, 'SELL', 1.1, 1.103));
  check_number('EDGE',   'calc_pips: exit equal to entry', 0, fn_calc_pips(v_pair, 'BUY', 1.1, 1.1));
  check_error('calc_pips: side HOLD', 'fn_calc_pips(' || v_pair || ', ''HOLD'', 1.1, 1.2)', -20002);
  check_error('calc_pips: pair 999 does not exist', 'fn_calc_pips(999, ''BUY'', 1.1, 1.2)', -20001);
  check_error('calc_pips: no exit price', 'fn_calc_pips(' || v_pair || ', ''BUY'', 1.1, NULL)', -20003);

  -- 3. fn_calc_position_size
  check_number('NORMAL', 'position_size: ACC-01, stop 30 pips away', 0.33, fn_calc_position_size(v_acc01, v_pair, 1.1, 1.097));
  check_number('NORMAL', 'position_size: ACC-07, SELL, stop 25 pips away', 0.98, fn_calc_position_size(v_acc07, v_pair, 1.1, 1.1025));
  check_number('EDGE',   'position_size: ACC-05 too small for a 400 pip stop', 0, fn_calc_position_size(v_acc05, v_pair, 1.1, 1.06));
  check_error('position_size: stop equal to entry', 'fn_calc_position_size(' || v_acc01 || ', ' || v_pair || ', 1.1, 1.1)', -20005);
  check_error('position_size: no stop-loss', 'fn_calc_position_size(' || v_acc01 || ', ' || v_pair || ', 1.1, NULL)', -20003);
  check_error('position_size: account 99999 does not exist', 'fn_calc_position_size(99999, ' || v_pair || ', 1.1, 1.09)', -20004);
  check_error('position_size: pair 999 does not exist', 'fn_calc_position_size(' || v_acc01 || ', 999, 1.1, 1.09)', -20001);

  -- 4. fn_is_market_open
  print_line('NORMAL', 'market_open: Wednesday 2019-01-09 10:00', 'Y', fn_is_market_open(v_pair, TO_DATE('2019-01-09 10:00', 'YYYY-MM-DD HH24:MI')));
  print_line('NORMAL', 'market_open: Saturday 2019-01-12 12:00', 'N', fn_is_market_open(v_pair, TO_DATE('2019-01-12 12:00', 'YYYY-MM-DD HH24:MI')));
  print_line('EDGE',   'market_open: 10:59 belongs to the 10:00 bar', 'Y', fn_is_market_open(v_pair, TO_DATE('2019-01-09 10:59', 'YYYY-MM-DD HH24:MI')));
  print_line('EDGE',   'market_open: last bar of the data, 2020-04-29 22:00', 'Y', fn_is_market_open(v_pair, TO_DATE('2020-04-29 22:00', 'YYYY-MM-DD HH24:MI')));
  print_line('EDGE',   'market_open: one hour after the last bar', 'N', fn_is_market_open(v_pair, TO_DATE('2020-04-29 22:00', 'YYYY-MM-DD HH24:MI') + 1/24));
  check_error('market_open: no date', 'fn_is_market_open(' || v_pair || ', NULL)', -20003);

  -- 5. fn_get_win_rate
  check_number('NORMAL', 'win_rate: ACC-01 won 24 of 50', 48, fn_get_win_rate(v_acc01));
  check_number('NORMAL', 'win_rate: ACC-03 won 15 of 50 (open trade not counted)', 30, fn_get_win_rate(v_acc03));
  SAVEPOINT before_new_account;
  INSERT INTO trading_account (trader_id, account_code, opening_balance, current_balance, opened_on)
  SELECT MIN(trader_id), 'TEST-01', 1000, 1000, TRUNC(SYSDATE) FROM trader;
  v_new := fn_get_account_id('TEST-01');
  check_number('EDGE',   'win_rate: new account with no trades', NULL, fn_get_win_rate(v_new));
  ROLLBACK TO SAVEPOINT before_new_account;
  check_error('win_rate: account 99999 does not exist', 'fn_get_win_rate(99999)', -20004);
  check_error('win_rate: no account given', 'fn_get_win_rate(NULL)', -20003);

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 105, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- All five functions must be VALID
SELECT object_name, object_type, status FROM user_objects WHERE object_type = 'FUNCTION' AND object_name LIKE 'FN%' ORDER BY object_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
