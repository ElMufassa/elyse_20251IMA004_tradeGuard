-- ============================================================
-- Script     : 04_pr_suspend_risky_accounts.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Suspend every active account that reached its daily loss limit on a given day
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Bulk processing: accounts are read in groups (BULK COLLECT) and updated in one step per group (FORALL).
-- Why: each separate UPDATE makes Oracle switch between PL/SQL and SQL. FORALL sends the whole group in one switch,
--      which matters when a broker has thousands of accounts. LIMIT keeps the memory small.
-- Parameter : p_suspended is OUT, the number of accounts suspended.
-- COMMIT    : not here, the calling program decides.
-- Errors    : ORA-20003 value missing

SET ECHO ON
SET DEFINE OFF
COLUMN object_name FORMAT A30

CREATE OR REPLACE PROCEDURE pr_suspend_risky_accounts (
  p_day        IN  DATE,
  p_suspended  OUT PLS_INTEGER
)
IS
  c_batch_size  CONSTANT PLS_INTEGER := 100;

  CURSOR cur_risky IS
    SELECT account_id
      FROM trading_account
     WHERE account_status = 'ACTIVE'
       AND risk_pkg.get_daily_loss(account_id, p_day) > 0
       AND risk_pkg.get_daily_loss(account_id, p_day) >= risk_pkg.get_daily_limit(account_id, p_day);

  TYPE t_account_ids IS TABLE OF trading_account.account_id%TYPE;
  v_account_ids    t_account_ids;
  e_missing_value  EXCEPTION;
BEGIN
  IF p_day IS NULL THEN
    RAISE e_missing_value;
  END IF;
  p_suspended := 0;

  OPEN cur_risky;
  LOOP
    FETCH cur_risky BULK COLLECT INTO v_account_ids LIMIT c_batch_size;
    EXIT WHEN v_account_ids.COUNT = 0;

    FORALL i IN 1 .. v_account_ids.COUNT
      UPDATE trading_account SET account_status = 'SUSPENDED' WHERE account_id = v_account_ids(i);

    p_suspended := p_suspended + SQL%ROWCOUNT;
  END LOOP;
  CLOSE cur_risky;
EXCEPTION
  WHEN e_missing_value THEN
    RAISE_APPLICATION_ERROR(-20003, 'Please give the day to check.');
  WHEN OTHERS THEN
    IF cur_risky%ISOPEN THEN
      CLOSE cur_risky;
    END IF;
    RAISE;
END pr_suspend_risky_accounts;
/

SHOW ERRORS PROCEDURE pr_suspend_risky_accounts

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PR_SUSPEND_RISKY_ACCOUNTS';
