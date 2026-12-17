-- ============================================================
-- Script     : 02_fn_get_upcoming_holidays.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : List the public holidays of the upcoming month, so employees can plan their work
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- "Upcoming month": from the given day up to the same day of the next month, not included.
--             ADD_MONTHS handles the difficult cases: 17 December -> 17 January of the next year, 31 January -> 28 February.
-- Returns   : the holidays as one text, or "none"
-- Errors    : ORA-20003 value missing

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A30

CREATE OR REPLACE FUNCTION fn_get_upcoming_holidays (
  p_date IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
  v_from           DATE := TRUNC(p_date);
  v_list           VARCHAR2(4000);
  e_missing_value  EXCEPTION;
BEGIN
  IF p_date IS NULL THEN
    RAISE e_missing_value;
  END IF;

  SELECT LISTAGG(holiday_name || ' ' || TO_CHAR(holiday_date, 'YYYY-MM-DD'), ', ') WITHIN GROUP (ORDER BY holiday_date)
    INTO v_list
    FROM holidays
   WHERE holiday_date >= v_from
     AND holiday_date < ADD_MONTHS(v_from, 1);

  RETURN NVL(v_list, 'none');
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give a date.');
END fn_get_upcoming_holidays;
/

SHOW ERRORS FUNCTION fn_get_upcoming_holidays

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_GET_UPCOMING_HOLIDAYS';
