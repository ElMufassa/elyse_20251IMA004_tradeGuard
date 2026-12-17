-- ============================================================
-- Script     : 06_trg_trade_rules.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Compound trigger on TRADE: the day rule, the risk rules and the audit log in one place
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- WHY A COMPOUND TRIGGER
--   The risk rules must READ the table TRADE (losses of the day) while TRADE is being changed. A simple FOR EACH ROW trigger
--   may not do that: Oracle stops with ORA-04091 "table is mutating", because the table is only half changed.
--   A compound trigger has several moments that share the same variables:
--     BEFORE STATEMENT : check the day, once
--     BEFORE EACH ROW  : check the stop-loss, which needs no table
--     AFTER EACH ROW   : only remember the rows to check
--     AFTER STATEMENT  : the table is stable again, so it can be read. Check the risk of the remembered rows.
--   PR_OPEN_TRADE already checks the rules. This trigger also protects the table against a direct INSERT or UPDATE.
-- LIMIT: only OPEN trades are checked. An UPDATE is checked when it makes the risk larger.

SET ECHO ON
SET DEFINE OFF
COLUMN trigger_name FORMAT A26
COLUMN table_name FORMAT A18
COLUMN trigger_type FORMAT A18

CREATE OR REPLACE TRIGGER trg_trade_rules
FOR INSERT OR UPDATE OR DELETE ON trade
COMPOUND TRIGGER

  -- Shared by the four moments. Created new for every statement.
  TYPE t_trades IS TABLE OF trade%ROWTYPE INDEX BY PLS_INTEGER;
  v_to_check    t_trades;
  v_audit_id    audit_log.audit_id%TYPE;
  v_row_count   PLS_INTEGER := 0;
  v_last_id     trade.trade_id%TYPE;

  BEFORE STATEMENT IS
  BEGIN
    audit_pkg.check_day('TRADE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END, v_audit_id);
  END BEFORE STATEMENT;

  BEFORE EACH ROW IS
    c_no_stop_loss  CONSTANT PLS_INTEGER := -20011;
    c_message       CONSTANT VARCHAR2(80) := 'Trade refused: every trade needs a stop-loss.';
  BEGIN
    IF (INSERTING OR UPDATING) AND :NEW.stop_loss IS NULL THEN
      audit_pkg.complete_attempt(v_audit_id, NULL, c_message, c_no_stop_loss);
      RAISE_APPLICATION_ERROR(c_no_stop_loss, c_message);
    END IF;
  END BEFORE EACH ROW;

  AFTER EACH ROW IS
    v_next  PLS_INTEGER;
  BEGIN
    v_row_count := v_row_count + 1;
    v_last_id := CASE WHEN DELETING THEN :OLD.trade_id ELSE :NEW.trade_id END;

    IF (INSERTING AND :NEW.trade_status = 'OPEN')
       OR (UPDATING AND :NEW.trade_status = 'OPEN'
           AND (:OLD.trade_status <> 'OPEN' OR :NEW.account_id <> :OLD.account_id OR :NEW.pair_id <> :OLD.pair_id
                OR :NEW.lots * ABS(:NEW.entry_price - :NEW.stop_loss) > :OLD.lots * ABS(:OLD.entry_price - :OLD.stop_loss))) THEN
      v_next := v_to_check.COUNT + 1;
      v_to_check(v_next).trade_id    := :NEW.trade_id;
      v_to_check(v_next).account_id  := :NEW.account_id;
      v_to_check(v_next).pair_id     := :NEW.pair_id;
      v_to_check(v_next).side        := :NEW.side;
      v_to_check(v_next).lots        := :NEW.lots;
      v_to_check(v_next).opened_at   := :NEW.opened_at;
      v_to_check(v_next).entry_price := :NEW.entry_price;
      v_to_check(v_next).stop_loss   := :NEW.stop_loss;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
    v_record_id  audit_log.record_id%TYPE;
  BEGIN
    FOR i IN 1 .. v_to_check.COUNT LOOP
      BEGIN
        risk_pkg.check_new_trade(v_to_check(i).account_id, v_to_check(i).pair_id, v_to_check(i).side, v_to_check(i).lots,
                                 v_to_check(i).opened_at, v_to_check(i).entry_price, v_to_check(i).stop_loss);
      EXCEPTION
        WHEN OTHERS THEN
          -- a refused INSERT never becomes a row, so its number is not logged
          IF UPDATING THEN
            v_record_id := v_to_check(i).trade_id;
          END IF;
          audit_pkg.complete_attempt(v_audit_id, v_record_id, SQLERRM, SQLCODE);
          RAISE;   -- one bad trade refuses the whole statement
      END;
    END LOOP;

    IF v_row_count = 1 THEN
      v_record_id := v_last_id;
    END IF;
    audit_pkg.complete_attempt(v_audit_id, v_record_id, v_row_count || ' row(s)');
  END AFTER STATEMENT;

END trg_trade_rules;
/

SHOW ERRORS TRIGGER trg_trade_rules

SELECT trigger_name, table_name, trigger_type, status FROM user_triggers WHERE trigger_name = 'TRG_TRADE_RULES';
