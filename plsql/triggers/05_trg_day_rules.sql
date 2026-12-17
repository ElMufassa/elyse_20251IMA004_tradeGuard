-- ============================================================
-- Script     : 05_trg_day_rules.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Five simple triggers: no change on weekdays or public holidays
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Protected tables: the trading data that employees work with. TRADE has its own trigger, see 06_trg_trade_rules.sql.
-- The market data (prices, news) is loaded from files. No employee gets the right to change it.
-- BEFORE + no FOR EACH ROW = the trigger runs once per statement, before any row is touched.
-- One simple trigger is enough here: the day rule does not need to look at the rows.

SET ECHO ON
SET DEFINE OFF
COLUMN trigger_name FORMAT A26
COLUMN table_name FORMAT A18
COLUMN trigger_type FORMAT A18

CREATE OR REPLACE TRIGGER trg_trader_day
BEFORE INSERT OR UPDATE OR DELETE ON trader
DECLARE
  v_audit_id  audit_log.audit_id%TYPE;
BEGIN
  audit_pkg.check_day('TRADER', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
END trg_trader_day;
/
SHOW ERRORS TRIGGER trg_trader_day

CREATE OR REPLACE TRIGGER trg_strategy_day
BEFORE INSERT OR UPDATE OR DELETE ON strategy
DECLARE
  v_audit_id  audit_log.audit_id%TYPE;
BEGIN
  audit_pkg.check_day('STRATEGY', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
END trg_strategy_day;
/
SHOW ERRORS TRIGGER trg_strategy_day

CREATE OR REPLACE TRIGGER trg_pair_spec_day
BEFORE INSERT OR UPDATE OR DELETE ON pair_spec
DECLARE
  v_audit_id  audit_log.audit_id%TYPE;
BEGIN
  audit_pkg.check_day('PAIR_SPEC', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
END trg_pair_spec_day;
/
SHOW ERRORS TRIGGER trg_pair_spec_day

CREATE OR REPLACE TRIGGER trg_trading_account_day
BEFORE INSERT OR UPDATE OR DELETE ON trading_account
DECLARE
  v_audit_id  audit_log.audit_id%TYPE;
BEGIN
  audit_pkg.check_day('TRADING_ACCOUNT', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
END trg_trading_account_day;
/
SHOW ERRORS TRIGGER trg_trading_account_day

CREATE OR REPLACE TRIGGER trg_risk_rule_day
BEFORE INSERT OR UPDATE OR DELETE ON risk_rule
DECLARE
  v_audit_id  audit_log.audit_id%TYPE;
BEGIN
  audit_pkg.check_day('RISK_RULE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
END trg_risk_rule_day;
/
SHOW ERRORS TRIGGER trg_risk_rule_day

-- 5 triggers, all ENABLED
SELECT trigger_name, table_name, trigger_type, status FROM user_triggers WHERE trigger_name LIKE 'TRG%DAY' ORDER BY trigger_name;
