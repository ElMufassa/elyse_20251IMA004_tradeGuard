-- ============================================================
-- Script     : 14_roles_and_users.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Access control: two roles with only the rights they need, and one test user for each
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run ONCE. SQL Developer asks for two passwords. Choose them yourself and remember them. They are never saved in this file.
-- To start again: DROP USER tg_employee; DROP USER tg_auditor; DROP ROLE tg_employee_role; DROP ROLE tg_auditor_role;
--                 DROP PROFILE tg_profile;
--
-- WHO CAN DO WHAT              read trades   read risk rules   read audit log   open and close trades     change a table directly
--   ELYSE_ADMIN (the owner)    yes           yes               yes              yes                       yes, on allowed days
--   employee                   yes           no                no               yes, with procedures      no
--   auditor                    yes           yes               yes              no                        no
-- The employee has no INSERT, UPDATE or DELETE right. The procedures run with the rights of their owner (definer rights),
-- so they can save the trade, but only after the risk rules and the day rule are checked.

SET ECHO OFF
SET VERIFY OFF
SET DEFINE ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN grantee FORMAT A18
COLUMN object_name FORMAT A26
COLUMN object_type FORMAT A12
COLUMN privilege FORMAT A10
COLUMN granted_role FORMAT A18
COLUMN username FORMAT A14
COLUMN profile FORMAT A12
COLUMN account_status FORMAT A14
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- 1. After 5 wrong passwords the user is locked for one hour, so a password cannot be guessed by trying
CREATE PROFILE tg_profile LIMIT FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1/24;

-- 2. Roles
CREATE ROLE tg_employee_role;
CREATE ROLE tg_auditor_role;

GRANT CREATE SESSION TO tg_employee_role;
GRANT SELECT ON trade                     TO tg_employee_role;
GRANT SELECT ON trading_account           TO tg_employee_role;
GRANT SELECT ON strategy                  TO tg_employee_role;
GRANT SELECT ON currency_pair             TO tg_employee_role;
GRANT SELECT ON holidays                  TO tg_employee_role;
GRANT EXECUTE ON pr_open_trade            TO tg_employee_role;
GRANT EXECUTE ON pr_close_trade           TO tg_employee_role;
GRANT EXECUTE ON pr_monthly_report        TO tg_employee_role;
GRANT EXECUTE ON pr_list_trades           TO tg_employee_role;
GRANT EXECUTE ON fn_get_block_reason      TO tg_employee_role;
GRANT EXECUTE ON fn_get_upcoming_holidays TO tg_employee_role;

GRANT CREATE SESSION TO tg_auditor_role;
GRANT SELECT ON trade                     TO tg_auditor_role;
GRANT SELECT ON trading_account           TO tg_auditor_role;
GRANT SELECT ON risk_rule                 TO tg_auditor_role;
GRANT SELECT ON holidays                  TO tg_auditor_role;
GRANT SELECT ON audit_log                 TO tg_auditor_role;
GRANT EXECUTE ON fn_get_block_reason      TO tg_auditor_role;

-- 3. Users. No quota: they cannot store anything themselves.
CREATE USER tg_employee IDENTIFIED BY "&employee_password" PROFILE tg_profile;
CREATE USER tg_auditor  IDENTIFIED BY "&auditor_password"  PROFILE tg_profile;
GRANT tg_employee_role TO tg_employee;
GRANT tg_auditor_role  TO tg_auditor;

-- 4. Check: 2 users, 2 roles granted, 17 rights on objects. No INSERT, UPDATE or DELETE in the list.
SELECT username, profile, account_status FROM dba_users WHERE username LIKE 'TG%' ORDER BY username;

SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('TG_EMPLOYEE', 'TG_AUDITOR') ORDER BY grantee;

SELECT grantee, type AS object_type, table_name AS object_name, privilege
  FROM dba_tab_privs
 WHERE owner = USER AND grantee IN ('TG_EMPLOYEE_ROLE', 'TG_AUDITOR_ROLE')
 ORDER BY grantee, type, table_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
