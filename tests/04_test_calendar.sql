-- ============================================================
-- Script     : 04_test_calendar.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Test the weekday and holiday functions with fixed dates, so the result is the same on every day
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- It only reads data.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
COLUMN today_is_blocked FORMAT A40
COLUMN upcoming_holidays FORMAT A130
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  v_pass  PLS_INTEGER := 0;
  v_fail  PLS_INTEGER := 0;

  PROCEDURE count_result(p_ok BOOLEAN) IS
  BEGIN
    IF p_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
  END count_result;

  PROCEDURE check_block(p_type VARCHAR2, p_when VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2) IS
    v_actual VARCHAR2(200) := NVL(fn_get_block_reason(TO_DATE(p_when, 'YYYY-MM-DD HH24:MI:SS')), 'allowed');
  BEGIN
    count_result(v_actual = p_expected);
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_actual = p_expected THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_when, 21)
                         || RPAD(p_test, 36) || RPAD(p_expected, 44) || v_actual);
  END check_block;

  PROCEDURE check_upcoming(p_type VARCHAR2, p_when DATE, p_test VARCHAR2, p_expected VARCHAR2) IS
    v_actual VARCHAR2(4000) := fn_get_upcoming_holidays(p_when);
  BEGIN
    count_result(v_actual = p_expected);
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_actual = p_expected THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9)
                         || TO_CHAR(p_when, 'YYYY-MM-DD') || '  upcoming: ' || p_test);
    DBMS_OUTPUT.PUT_LINE('      expected: ' || p_expected);
    DBMS_OUTPUT.PUT_LINE('      actual  : ' || v_actual);
  END check_upcoming;
BEGIN
  DBMS_OUTPUT.PUT_LINE('RESULT ' || RPAD('TYPE', 8) || RPAD('DATE AND TIME', 21) || RPAD('TEST', 36) || RPAD('EXPECTED', 44) || 'ACTUAL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 160, '-'));

  -- A. Is the day blocked?
  check_block('NORMAL', '2026-12-17 10:00:00', 'a Thursday', 'weekday (Thursday)');
  check_block('NORMAL', '2026-12-19 10:00:00', 'a Saturday', 'allowed');
  check_block('NORMAL', '2026-12-20 10:00:00', 'a Sunday', 'allowed');
  check_block('EDGE',   '2026-12-18 23:59:59', 'last second of Friday', 'weekday (Friday)');
  check_block('EDGE',   '2026-12-19 00:00:00', 'first second of Saturday', 'allowed');
  check_block('EDGE',   '2026-12-20 23:59:59', 'last second of Sunday', 'allowed');
  check_block('EDGE',   '2026-12-21 00:00:00', 'first second of Monday', 'weekday (Monday)');
  check_block('NORMAL', '2026-12-26 10:00:00', 'a holiday on a Saturday', 'public holiday (Boxing Day)');
  check_block('EDGE',   '2027-01-01 10:00:00', 'a holiday on a weekday', 'public holiday (New Year''s Day)');
  check_block('EDGE',   '2027-01-02 10:00:00', 'a holiday after the year changes', 'public holiday (Day after New Year''s Day)');

  -- B. Holidays of the upcoming month
  check_upcoming('NORMAL', DATE '2026-12-17', 'the month goes into the next year',
                 'Christmas Day 2026-12-25, Boxing Day 2026-12-26, New Year''s Day 2027-01-01, Day after New Year''s Day 2027-01-02');
  check_upcoming('EDGE',   DATE '2026-12-31', 'last day of the year', 'New Year''s Day 2027-01-01, Day after New Year''s Day 2027-01-02');
  check_upcoming('EDGE',   DATE '2027-01-31', 'last day of a month, the next month is shorter', 'National Heroes'' Day 2027-02-01');
  check_upcoming('NORMAL', DATE '2027-09-01', 'a month without holidays', 'none');

  -- C. Invalid input
  DECLARE
    v_result VARCHAR2(200);
  BEGIN
    v_result := fn_get_block_reason(NULL);
    count_result(FALSE);
    DBMS_OUTPUT.PUT_LINE('FAIL  INVALID  no date given: expected ORA-20003, no error');
  EXCEPTION
    WHEN OTHERS THEN
      count_result(SQLCODE = -20003);
      DBMS_OUTPUT.PUT_LINE(CASE WHEN SQLCODE = -20003 THEN 'PASS' ELSE 'FAIL' END || '  INVALID  no date given: expected ORA-20003, actual ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 160, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- Today, with no date given
SELECT NVL(fn_get_block_reason, 'allowed') AS today_is_blocked FROM dual;
SELECT fn_get_upcoming_holidays AS upcoming_holidays FROM dual;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
