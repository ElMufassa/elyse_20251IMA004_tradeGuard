-- ============================================================
-- Script     : 13_audit_tables.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Phase VI: create the HOLIDAYS and AUDIT_LOG tables and load the public holidays of Rwanda
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run ONCE. To start again: DROP TABLE audit_log PURGE; DROP TABLE holidays PURGE;

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN holiday_name FORMAT A42
COLUMN week_day FORMAT A10
COLUMN table_name FORMAT A12
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- 1. HOLIDAYS: one row per public holiday. The date is the key, because a day is a holiday once.
CREATE TABLE holidays (
  holiday_date  DATE          CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name  VARCHAR2(60)  CONSTRAINT nn_holidays_holiday_name NOT NULL,
  CONSTRAINT pk_holidays PRIMARY KEY (holiday_date) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE tradeguard_data;

-- 2. AUDIT_LOG: one row per attempt to change a protected table, allowed or denied.
--    No foreign key to TRADE on purpose: a denied trade is never saved, so there would be no row to point to.
CREATE TABLE audit_log (
  audit_id     NUMBER(12) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_audit_log_audit_id NOT NULL,
  user_name    VARCHAR2(128) CONSTRAINT nn_audit_log_user_name NOT NULL,
  action_time  TIMESTAMP(0)  DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_action_time NOT NULL,
  table_name   VARCHAR2(30)  CONSTRAINT nn_audit_log_table_name NOT NULL,
  operation    VARCHAR2(10)  CONSTRAINT nn_audit_log_operation NOT NULL,
  result       VARCHAR2(7)   CONSTRAINT nn_audit_log_result NOT NULL,
  record_id    NUMBER(10),
  error_code   NUMBER(5),
  reason       VARCHAR2(400),
  CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT ck_audit_log_operation CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE', 'SET DATE')),
  CONSTRAINT ck_audit_log_result CHECK (result IN ('ALLOWED', 'DENIED')),
  -- a denial without an explanation would be useless
  CONSTRAINT ck_audit_log_reason CHECK (result = 'ALLOWED' OR reason IS NOT NULL)
) TABLESPACE tradeguard_data;

CREATE INDEX idx_audit_log_action_time ON audit_log (action_time) TABLESPACE tradeguard_idx;

-- 3. Public holidays of Rwanda, from 25 December 2026 to the end of 2027
--    A holiday that falls on a weekend gives a day off on the next working day. Those extra days are not stored,
--    because they are always working days, and the weekday rule already blocks them.
--    Eid al-Fitr and Eid al-Adha depend on the moon. Add them when the government announces the dates, for example:
--      INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE 'yyyy-mm-dd', 'Eid al-Adha');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-02', 'Day after New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-02-01', 'National Heroes'' Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-26', 'Good Friday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-29', 'Easter Monday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-01', 'Labour Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-04', 'Liberation Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-06', 'Umuganura Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-15', 'Assumption Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-26', 'Boxing Day');
COMMIT;

-- 4. Check: 15 holidays, and 4 + 10 constraints, all ENABLED and VALIDATED
SELECT TO_CHAR(holiday_date, 'YYYY-MM-DD') AS holiday_date, TO_CHAR(holiday_date, 'fmDay') AS week_day, holiday_name
  FROM holidays ORDER BY holidays.holiday_date;

SELECT table_name, status, validated, COUNT(*) AS constraint_count
  FROM user_constraints WHERE table_name IN ('HOLIDAYS', 'AUDIT_LOG')
 GROUP BY table_name, status, validated ORDER BY table_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
