-- ============================================================
-- Script     : 01_fn_get_block_reason.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Is this day a weekday or a public holiday? Returns the reason why changes are blocked
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Returns   : NULL when changes are allowed (a weekend day that is not a holiday), otherwise the reason as text.
-- Parameter : p_date is today by default. Another date can be given, so a weekend can be tested on a working day.
-- Errors    : ORA-20003 value missing

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A30

CREATE OR REPLACE FUNCTION fn_get_block_reason (
  p_date IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
  v_day            DATE := TRUNC(p_date);          -- midnight, so the hour does not matter
  v_day_number     PLS_INTEGER;
  v_holiday_name   holidays.holiday_name%TYPE;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_date IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- 1. Holiday first: "New Year's Day" explains more than "Friday"
  BEGIN
    SELECT holiday_name INTO v_holiday_name FROM holidays WHERE holiday_date = v_day;
    RETURN 'public holiday (' || v_holiday_name || ')';
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      NULL;                                        -- not a holiday: continue with the weekday check
  END;

  -- 2. Days since Monday: 0 = Monday ... 4 = Friday, 5 = Saturday, 6 = Sunday.
  --    TRUNC(..., 'IW') is always Monday. TO_CHAR(..., 'D') changes with the country settings, so it is not safe here.
  v_day_number := v_day - TRUNC(v_day, 'IW');
  IF v_day_number <= 4 THEN
    RETURN 'weekday (' || TO_CHAR(v_day, 'fmDay', 'NLS_DATE_LANGUAGE=ENGLISH') || ')';
  END IF;

  RETURN NULL;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give a date.');
END fn_get_block_reason;
/

SHOW ERRORS FUNCTION fn_get_block_reason

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_GET_BLOCK_REASON';
