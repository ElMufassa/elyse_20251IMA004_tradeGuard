-- ============================================================
-- Script     : 01_risk_pkg_spec.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Package RISK_PKG, specification: the public part of the risk rules
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run it after the five functions and before 02_risk_pkg_body.sql.
-- Why a package: these subprograms all answer one question, "is this trade safe for this account?".

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A26

CREATE OR REPLACE PACKAGE risk_pkg AS
  -- Values that may change later are written once, here
  c_timeframe  CONSTANT timeframe.timeframe_code%TYPE := 'H1';   -- bars used for prices
  c_min_lots   CONSTANT trade.lots%TYPE := 0.01;                 -- smallest trade a broker accepts

  -- Money lost if the stop-loss is hit, in US dollars
  FUNCTION calc_risk_usd (
    p_pair_id      IN trade.pair_id%TYPE,
    p_lots         IN trade.lots%TYPE,
    p_entry_price  IN trade.entry_price%TYPE,
    p_stop_loss    IN trade.stop_loss%TYPE
  ) RETURN NUMBER;

  -- Net loss of an account on one day, in US dollars (0 if the day made a profit)
  FUNCTION get_daily_loss (
    p_account_id  IN trade.account_id%TYPE,
    p_day         IN DATE
  ) RETURN NUMBER;

  -- Largest loss allowed on that day, in US dollars
  FUNCTION get_daily_limit (
    p_account_id  IN trade.account_id%TYPE,
    p_day         IN DATE
  ) RETURN NUMBER;

  -- The gatekeeper: does nothing if the trade respects every rule, raises an error if it breaks one
  PROCEDURE check_new_trade (
    p_account_id   IN trade.account_id%TYPE,
    p_pair_id      IN trade.pair_id%TYPE,
    p_side         IN trade.side%TYPE,
    p_lots         IN trade.lots%TYPE,
    p_opened_at    IN trade.opened_at%TYPE,
    p_entry_price  IN trade.entry_price%TYPE,
    p_stop_loss    IN trade.stop_loss%TYPE
  );
END risk_pkg;
/

SHOW ERRORS PACKAGE risk_pkg

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'RISK_PKG';
