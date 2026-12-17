-- ============================================================
-- Script     : 06_test_access.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test what an employee and an auditor can and cannot do
-- ============================================================
-- Run it TWICE, press F5: first with the SQL Developer connection TG_Employee, then with the connection TG_Auditor.
-- The script sees who is connected and expects the results of that user. Everything is undone with ROLLBACK.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
COLUMN role FORMAT A20
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  v_pass           PLS_INTEGER := 0;
  v_fail           PLS_INTEGER := 0;
  v_open_expected  VARCHAR2(20);
  e_wrong_user     EXCEPTION;

  PROCEDURE print_line(p_test VARCHAR2, p_employee VARCHAR2, p_auditor VARCHAR2, p_actual VARCHAR2, p_detail VARCHAR2 DEFAULT NULL) IS
    v_expected VARCHAR2(20) := CASE USER WHEN 'TG_EMPLOYEE' THEN p_employee ELSE p_auditor END;
    v_ok       BOOLEAN := v_expected = p_actual;
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(USER, 13) || RPAD(p_test, 54)
                         || RPAD(v_expected, 12) || RPAD(p_actual, 12) || p_detail);
  END print_line;

  -- These errors mean "you do not have the right":
  --   ORA-00942 table not visible, ORA-01031 and ORA-41900 right missing, ORA-04080 trigger not visible, ORA-06550 procedure not visible
  PROCEDURE print_error(p_test VARCHAR2, p_employee VARCHAR2, p_auditor VARCHAR2, p_code NUMBER, p_message VARCHAR2) IS
  BEGIN
    print_line(p_test, p_employee, p_auditor, CASE WHEN p_code IN (-942, -1031, -41900, -4080, -6550) THEN 'blocked' ELSE 'ORA' || p_code END,
               SUBSTR(REPLACE(p_message, CHR(10), ' '), 1, 90));
  END print_error;

  PROCEDURE try_select(p_test VARCHAR2, p_employee VARCHAR2, p_auditor VARCHAR2, p_table VARCHAR2) IS
    v_count PLS_INTEGER;
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM elyse_admin.' || DBMS_ASSERT.SIMPLE_SQL_NAME(p_table) INTO v_count;
    print_line(p_test, p_employee, p_auditor, 'allowed', v_count || ' rows');
  EXCEPTION
    WHEN OTHERS THEN
      print_error(p_test, p_employee, p_auditor, SQLCODE, SQLERRM);
  END try_select;

  PROCEDURE try_run(p_test VARCHAR2, p_employee VARCHAR2, p_auditor VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    print_line(p_test, p_employee, p_auditor, 'allowed');
  EXCEPTION
    WHEN OTHERS THEN
      print_error(p_test, p_employee, p_auditor, SQLCODE, SQLERRM);
  END try_run;
BEGIN
  IF USER NOT IN ('TG_EMPLOYEE', 'TG_AUDITOR') THEN
    RAISE e_wrong_user;
  END IF;
  v_open_expected := CASE WHEN elyse_admin.fn_get_block_reason IS NULL THEN 'allowed' ELSE 'ORA-20030' END;

  DBMS_OUTPUT.PUT_LINE('RESULT' || RPAD('USER', 13) || RPAD('TEST', 54) || RPAD('EXPECTED', 12) || RPAD('ACTUAL', 12) || 'DETAIL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 180, '-'));
  -- A. Reading
  try_select('read TRADE', 'allowed', 'allowed', 'trade');
  try_select('read RISK_RULE', 'blocked', 'allowed', 'risk_rule');
  try_select('read AUDIT_LOG', 'blocked', 'allowed', 'audit_log');

  -- B. Changing a table directly
  try_run('INSERT into TRADER', 'blocked', 'blocked',
          q'[INSERT INTO elyse_admin.trader (alias) VALUES ('T-HACK')]');
  try_run('UPDATE a balance', 'blocked', 'blocked',
          q'[UPDATE elyse_admin.trading_account SET current_balance = 1000000 WHERE account_code = 'ACC-01']');
  try_run('DELETE trades', 'blocked', 'blocked',
          q'[DELETE FROM elyse_admin.trade]');

  -- C. Going around the rules
  try_run('DELETE the audit log', 'blocked', 'blocked',
          q'[DELETE FROM elyse_admin.audit_log]');
  try_run('DELETE a holiday', 'blocked', 'blocked',
          q'[DELETE FROM elyse_admin.holidays]');
  try_run('switch off the trigger on TRADE', 'blocked', 'blocked',
          q'[ALTER TRIGGER elyse_admin.trg_trade_rules DISABLE]');
  try_run('set a test date to pretend it is a weekend', 'blocked', 'blocked',
          q'[BEGIN elyse_admin.audit_pkg.set_test_date(DATE '2026-12-19'); END;]');

  -- D. Working with the procedures
  try_run('run the monthly report', 'allowed', 'blocked',
          q'[DECLARE v_count PLS_INTEGER; v_net NUMBER; BEGIN elyse_admin.pr_monthly_report('ACC-01', DATE '2019-02-01', v_count, v_net); END;]');
  try_run('open a correct trade (depends on the day of today)', v_open_expected, 'blocked',
          q'[DECLARE v_lots NUMBER := 0.1; v_id NUMBER;
             BEGIN elyse_admin.pr_open_trade('ACC-04', 'EURUSD', 'BUY', TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI'), 1.08133, v_lots, v_id); END;]');

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 180, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
EXCEPTION
  WHEN e_wrong_user THEN
    DBMS_OUTPUT.PUT_LINE('You are connected as ' || USER || '. Choose the connection of TG_EMPLOYEE or TG_AUDITOR and run again.');
END;
/

SELECT role FROM session_roles ORDER BY role;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
