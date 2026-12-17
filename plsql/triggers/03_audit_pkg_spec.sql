-- ============================================================
-- Script     : 03_audit_pkg_spec.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Package AUDIT_PKG, specification: the day rule and the audit log, used by every trigger
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the two calendar functions and before 04_audit_pkg_body.sql.

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PACKAGE audit_pkg AS
  -- Called by every trigger BEFORE the change. It logs the attempt, then stops it with ORA-20030 on a blocked day.
  -- ALLOWED means: our rules let it through. A constraint of the table, for example a duplicate alias, can still refuse it.
  -- The OUT parameter is the number of the log row, so a later check can complete that row.
  PROCEDURE check_day (
    p_table_name  IN  audit_log.table_name%TYPE,
    p_operation   IN  audit_log.operation%TYPE,
    p_audit_id    OUT audit_log.audit_id%TYPE
  );

  -- Completes the log row of an attempt. With an error code, the result changes from ALLOWED to DENIED.
  PROCEDURE complete_attempt (
    p_audit_id    IN audit_log.audit_id%TYPE,
    p_record_id   IN audit_log.record_id%TYPE,
    p_reason      IN VARCHAR2,
    p_error_code  IN audit_log.error_code%TYPE DEFAULT NULL
  );

  -- Logs a request that was refused before it reached the table, so no trigger could see it
  PROCEDURE log_denied (
    p_table_name  IN audit_log.table_name%TYPE,
    p_operation   IN audit_log.operation%TYPE,
    p_error_code  IN audit_log.error_code%TYPE,
    p_reason      IN VARCHAR2
  );

  -- FOR TESTS ONLY: pretend that today is another day, in this session only. NULL goes back to the real date.
  -- Only the owner of the package may use it, and each use is written in the audit log.
  PROCEDURE set_test_date (
    p_date IN DATE
  );
END audit_pkg;
/

SHOW ERRORS PACKAGE audit_pkg

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'AUDIT_PKG';
