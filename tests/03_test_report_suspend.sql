-- ============================================================
-- Script     : 03_test_report_suspend.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test PR_MONTHLY_REPORT and PR_SUSPEND_RISKY_ACCOUNTS
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the four procedures. The test losses and suspensions are undone with ROLLBACK at the end.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
COLUMN object_name FORMAT A30
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- Since Phase VI, changes are blocked on weekdays. The test uses a Saturday, so it works on every day.
EXEC audit_pkg.set_test_date(DATE '2026-12-19')

DECLARE
  c_day    CONSTANT DATE := DATE '2020-04-29';
  v_pair   trade.pair_id%TYPE;
  v_count  PLS_INTEGER;
  v_lots   trade.lots%TYPE;
  v_id     trade.trade_id%TYPE;
  v_pass   PLS_INTEGER := 0;
  v_fail   PLS_INTEGER := 0;

  PROCEDURE print_line(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := NVL(p_expected, 'NULL') = NVL(p_actual, 'NULL');
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_test, 58)
                         || RPAD(NVL(p_expected, 'NULL'), 18) || NVL(p_actual, 'NULL'));
  END print_line;

  PROCEDURE try_report(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_account VARCHAR2, p_month DATE) IS
    v_trades  PLS_INTEGER;
    v_net     NUMBER;
  BEGIN
    pr_monthly_report(p_account, p_month, v_trades, v_net);
    print_line(p_type, p_test, p_expected, v_trades || ' / ' || TO_CHAR(v_net, 'FM999990.00'));
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_report;

  PROCEDURE try_suspend(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_day DATE) IS
    v_suspended PLS_INTEGER;
  BEGIN
    pr_suspend_risky_accounts(p_day, v_suspended);
    print_line(p_type, p_test, p_expected, TO_CHAR(v_suspended));
  EXCEPTION
    WHEN OTHERS THEN
      print_line(p_type, p_test, p_expected, 'ORA' || SQLCODE);
  END try_suspend;

  FUNCTION status_of(p_code VARCHAR2) RETURN VARCHAR2 IS
    v_status trading_account.account_status%TYPE;
  BEGIN
    SELECT account_status INTO v_status FROM trading_account WHERE account_code = p_code;
    RETURN v_status;
  END status_of;

  PROCEDURE add_loss(p_code VARCHAR2, p_loss NUMBER) IS
  BEGIN
    INSERT INTO trade (account_id, pair_id, side, lots, opened_at, entry_price, stop_loss, trade_status, closed_at, exit_price, profit_usd)
    VALUES (fn_get_account_id(p_code), v_pair, 'BUY', 0.1, c_day, 1.09, 1.08, 'CLOSED', c_day + 8/24, 1.085, -p_loss);
  END add_loss;
BEGIN
  SELECT pair_id INTO v_pair FROM currency_pair WHERE pair_code = 'EURUSD';

  -- A. Monthly report: expected is "trades / net profit"
  try_report('NORMAL',  'report: ACC-01, February 2019', '2 / -94.00', 'ACC-01', DATE '2019-02-01');
  try_report('EDGE',    'report: any day of the month gives the same report', '2 / -94.00', 'ACC-01', DATE '2019-02-28');
  try_report('EDGE',    'report: month without any trade', '0 / 0.00', 'ACC-01', DATE '2017-01-01');
  try_report('INVALID', 'report: account ACC-99 does not exist', 'ORA-20004', 'ACC-99', DATE '2019-02-01');
  try_report('INVALID', 'report: no month', 'ORA-20003', 'ACC-01', NULL);

  -- B. Suspension. Daily limits on this day: ACC-02 = 496.751, ACC-04 = 475.353, ACC-06 = 305.0888 USD
  try_suspend('NORMAL', 'suspend: a day without losses', '0', c_day);
  add_loss('ACC-02', 496.76);   -- above its limit
  add_loss('ACC-06', 305.09);   -- above its limit
  add_loss('ACC-04', 475.35);   -- just below its limit
  add_loss('ACC-08', 500);      -- already suspended, must not be counted
  try_suspend('NORMAL', 'suspend: two accounts reached their limit', '2', c_day);
  print_line('NORMAL', 'suspend: ACC-02 is now', 'SUSPENDED', status_of('ACC-02'));
  print_line('EDGE',   'suspend: ACC-04, just below its limit, is still', 'ACTIVE', status_of('ACC-04'));
  try_suspend('EDGE',   'suspend: a second run finds nobody new', '0', c_day);
  BEGIN
    pr_open_trade('ACC-02', 'EURUSD', 'BUY', c_day + 12/24, 1.08133, v_lots, v_id);
    print_line('INVALID', 'a suspended account cannot open a trade', 'ORA-20010', 'no error');
  EXCEPTION
    WHEN OTHERS THEN
      print_line('INVALID', 'a suspended account cannot open a trade', 'ORA-20010', 'ORA' || SQLCODE);
  END;
  try_suspend('INVALID', 'suspend: no day', 'ORA-20003', NULL);

  ROLLBACK;
  SELECT COUNT(*) INTO v_count FROM trading_account WHERE account_status = 'SUSPENDED';
  print_line('PROOF', 'after ROLLBACK: only ACC-08 is suspended', '1 / SUSPENDED', v_count || ' / ' || status_of('ACC-08'));

  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- Back to the real date
EXEC audit_pkg.set_test_date(NULL)

-- Every object must be VALID: 7 functions, 5 procedures, 2 packages (each with a specification and a body)
SELECT object_type, object_name, status FROM user_objects
 WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY') ORDER BY object_type, object_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
