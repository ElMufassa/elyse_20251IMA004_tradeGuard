-- ============================================================
-- Script     : 04_audit_pkg_body.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Package AUDIT_PKG, body: the day rule and the audit log
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Errors    : ORA-20030 change refused on a weekday or a public holiday, ORA-20031 only the owner may set a test date
--
-- THE MOST IMPORTANT IDEA: PRAGMA AUTONOMOUS_TRANSACTION
--   When a trigger refuses a change, Oracle undoes everything the statement did. A normal INSERT into AUDIT_LOG would be
--   undone too. An autonomous transaction is separate: its COMMIT saves only the log row, and the change itself stays undone.

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PACKAGE BODY audit_pkg AS

  g_test_date  DATE;   -- PRIVATE: NULL means "use the real date". Every session has its own copy.

  -- PRIVATE: first line of the text, without "ORA-20014: ", and with a mark if a test date was used
  FUNCTION format_reason (
    p_text IN VARCHAR2
  ) RETURN VARCHAR2
  IS
    v_text VARCHAR2(4000);
  BEGIN
    v_text := REGEXP_REPLACE(REGEXP_SUBSTR(p_text, '[^' || CHR(10) || ']+'), '^ORA-[0-9]+: ');
    IF g_test_date IS NOT NULL THEN
      v_text := SUBSTR(v_text, 1, 370) || ' [test date ' || TO_CHAR(g_test_date, 'YYYY-MM-DD') || ']';
    END IF;
    RETURN SUBSTR(v_text, 1, 400);
  END format_reason;

  -- PRIVATE: writes one row and saves it in its own transaction
  FUNCTION add_row (
    p_table_name  IN audit_log.table_name%TYPE,
    p_operation   IN audit_log.operation%TYPE,
    p_result      IN audit_log.result%TYPE,
    p_error_code  IN audit_log.error_code%TYPE,
    p_reason      IN VARCHAR2
  ) RETURN audit_log.audit_id%TYPE
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_audit_id  audit_log.audit_id%TYPE;
    v_reason    audit_log.reason%TYPE := format_reason(p_reason);
  BEGIN
    -- SESSION_USER is the person who is connected, even when the code belongs to ELYSE_ADMIN
    INSERT INTO audit_log (user_name, table_name, operation, result, error_code, reason)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), p_table_name, p_operation, p_result, p_error_code, v_reason)
    RETURNING audit_id INTO v_audit_id;
    COMMIT;   -- saves only this row, not the work of the user
    RETURN v_audit_id;
  END add_row;

  PROCEDURE check_day (
    p_table_name  IN  audit_log.table_name%TYPE,
    p_operation   IN  audit_log.operation%TYPE,
    p_audit_id    OUT audit_log.audit_id%TYPE
  )
  IS
    c_denied      CONSTANT PLS_INTEGER := -20030;
    v_today       DATE := NVL(g_test_date, SYSDATE);
    v_block       VARCHAR2(200) := fn_get_block_reason(v_today);
  BEGIN
    IF v_block IS NULL THEN
      p_audit_id := add_row(p_table_name, p_operation, 'ALLOWED', NULL, 'weekend, not a holiday');
    ELSE
      p_audit_id := add_row(p_table_name, p_operation, 'DENIED', c_denied, v_block);
      RAISE_APPLICATION_ERROR(c_denied, p_operation || ' on ' || p_table_name || ' refused: ' || TO_CHAR(v_today, 'YYYY-MM-DD')
                                        || ' is a ' || v_block || '. Changes are only possible on Saturday and Sunday,'
                                        || ' except public holidays. Holidays of the upcoming month: '
                                        || fn_get_upcoming_holidays(v_today) || '.');
    END IF;
  END check_day;

  PROCEDURE complete_attempt (
    p_audit_id    IN audit_log.audit_id%TYPE,
    p_record_id   IN audit_log.record_id%TYPE,
    p_reason      IN VARCHAR2,
    p_error_code  IN audit_log.error_code%TYPE DEFAULT NULL
  )
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_reason  audit_log.reason%TYPE := format_reason(p_reason);
  BEGIN
    UPDATE audit_log
       SET record_id  = p_record_id,
           reason     = v_reason,
           error_code = p_error_code,
           result     = CASE WHEN p_error_code IS NULL THEN 'ALLOWED' ELSE 'DENIED' END
     WHERE audit_id = p_audit_id;
    COMMIT;
  END complete_attempt;

  PROCEDURE log_denied (
    p_table_name  IN audit_log.table_name%TYPE,
    p_operation   IN audit_log.operation%TYPE,
    p_error_code  IN audit_log.error_code%TYPE,
    p_reason      IN VARCHAR2
  )
  IS
    v_audit_id  audit_log.audit_id%TYPE;
  BEGIN
    v_audit_id := add_row(p_table_name, p_operation, 'DENIED', p_error_code, p_reason);
  END log_denied;

  PROCEDURE set_test_date (
    p_date IN DATE
  )
  IS
    v_audit_id    audit_log.audit_id%TYPE;
    e_not_owner   EXCEPTION;
  BEGIN
    -- CURRENT_USER is the owner of this package, SESSION_USER is the person who is connected
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> SYS_CONTEXT('USERENV', 'CURRENT_USER') THEN
      RAISE e_not_owner;
    END IF;
    g_test_date := p_date;
    v_audit_id := add_row('AUDIT_PKG', 'SET DATE', 'ALLOWED', NULL,
                          CASE WHEN p_date IS NULL THEN 'back to the real date' ELSE 'test date switched on' END);
  EXCEPTION
    WHEN e_not_owner THEN
      v_audit_id := add_row('AUDIT_PKG', 'SET DATE', 'DENIED', -20031, 'only the owner may set a test date');
      RAISE_APPLICATION_ERROR(-20031, 'Only the owner of AUDIT_PKG may set a test date.');
  END set_test_date;

END audit_pkg;
/

SHOW ERRORS PACKAGE BODY audit_pkg

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'AUDIT_PKG';
