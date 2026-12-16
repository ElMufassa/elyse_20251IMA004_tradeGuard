-- ============================================================
-- Script     : 04_fn_is_market_open.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Validation: was the forex market open for this pair at this time? Returns Y or N
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Rule      : the market was open if a real price bar exists for that hour. Weekends and holidays have no bars.
-- Called by : open_trade and close_trade. It returns Y/N (not BOOLEAN), so it can also be used in a query.
-- Errors    : ORA-20003 value missing

SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_is_market_open (
  p_pair_id   IN price_bar.pair_id%TYPE,
  p_datetime  IN price_bar.bar_datetime%TYPE
) RETURN VARCHAR2
IS
  v_bar_count      PLS_INTEGER;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_pair_id IS NULL OR p_datetime IS NULL THEN
    RAISE e_missing_value;
  END IF;

  -- TRUNC(..., 'HH24') turns 10:45 into 10:00, the start of its bar
  SELECT COUNT(*) INTO v_bar_count
    FROM price_bar
   WHERE pair_id = p_pair_id
     AND bar_datetime = TRUNC(p_datetime, 'HH24');

  RETURN CASE WHEN v_bar_count > 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Pair and date are both required.');
END fn_is_market_open;
/

SHOW ERRORS FUNCTION fn_is_market_open

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'FN_IS_MARKET_OPEN';
