-- ============================================================
-- Script     : 07_test_sql_injection.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Show how SQL injection works on unsafe code, and prove that the stored code refuses it
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- The unsafe function exists only inside this test. It is never stored in the database.
-- The attack text closes the quote and adds a condition that is always true:   ACC-01' OR '1'='1
-- It only reads data, except one row in AUDIT_LOG for the refused trade.

SET ECHO OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

DECLARE
  c_attack      CONSTANT VARCHAR2(40) := 'ACC-01'' OR ''1''=''1';
  v_all_trades  PLS_INTEGER;
  v_acc_trades  PLS_INTEGER;
  v_best        NUMBER;
  v_count       PLS_INTEGER;
  v_net         NUMBER;
  v_id          NUMBER;
  v_lots        trade.lots%TYPE := 0.1;
  v_pass        PLS_INTEGER := 0;
  v_fail        PLS_INTEGER := 0;

  PROCEDURE print_line(p_type VARCHAR2, p_test VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := NVL(p_expected, 'NULL') = NVL(p_actual, 'NULL');
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_type, 9) || RPAD(p_test, 72)
                         || RPAD(NVL(p_expected, 'NULL'), 12) || NVL(p_actual, 'NULL'));
  END print_line;

  -- UNSAFE: the text of the user becomes part of the command
  FUNCTION count_unsafe(p_account_code VARCHAR2) RETURN PLS_INTEGER IS
    v_sql    VARCHAR2(500);
    v_result PLS_INTEGER;
  BEGIN
    v_sql := 'SELECT COUNT(*) FROM trade t JOIN trading_account a ON a.account_id = t.account_id WHERE a.account_code = '''
             || p_account_code || '''';
    DBMS_OUTPUT.PUT_LINE('      command: ' || SUBSTR(v_sql, INSTR(v_sql, 'WHERE')));
    EXECUTE IMMEDIATE v_sql INTO v_result;
    RETURN v_result;
  END count_unsafe;

  -- SAFE: the same query, but the text of the user is a bind variable
  FUNCTION count_safe(p_account_code VARCHAR2) RETURN PLS_INTEGER IS
    v_result PLS_INTEGER;
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM trade t JOIN trading_account a ON a.account_id = t.account_id WHERE a.account_code = :account_code'
      INTO v_result USING p_account_code;
    RETURN v_result;
  END count_safe;

  -- returns the profit of the first trade in the list, or the error number
  FUNCTION first_profit(p_account VARCHAR2, p_order VARCHAR2, p_direction VARCHAR2) RETURN VARCHAR2 IS
    v_trades     SYS_REFCURSOR;
    v_trade_id   trade.trade_id%TYPE;
    v_opened_at  trade.opened_at%TYPE;
    v_closed_at  trade.closed_at%TYPE;
    v_side       trade.side%TYPE;
    v_size       trade.lots%TYPE;
    v_profit     trade.profit_usd%TYPE;
  BEGIN
    pr_list_trades(p_account, v_trades, p_order, p_direction);
    FETCH v_trades INTO v_trade_id, v_opened_at, v_closed_at, v_side, v_size, v_profit;
    CLOSE v_trades;
    RETURN TO_CHAR(v_profit);
  EXCEPTION
    WHEN OTHERS THEN
      RETURN 'ORA' || SQLCODE;
  END first_profit;
BEGIN
  SELECT COUNT(*) INTO v_all_trades FROM trade;
  SELECT COUNT(*), MAX(t.profit_usd) INTO v_acc_trades, v_best
    FROM trade t JOIN trading_account a ON a.account_id = t.account_id WHERE a.account_code = 'ACC-01';

  DBMS_OUTPUT.PUT_LINE('RESULT ' || RPAD('TYPE', 8) || RPAD('TEST', 72) || RPAD('EXPECTED', 12) || 'ACTUAL');
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 115, '-'));

  -- A. The same two texts, with unsafe and with safe code
  print_line('UNSAFE', 'normal text ACC-01: trades of one account', TO_CHAR(v_acc_trades), TO_CHAR(count_unsafe('ACC-01')));
  print_line('UNSAFE', 'ATTACK SUCCEEDS: the trades of every account', TO_CHAR(v_all_trades), TO_CHAR(count_unsafe(c_attack)));
  print_line('SAFE',   'same attack, bind variable: no account has this strange name', '0', TO_CHAR(count_safe(c_attack)));

  -- B. The same attack on the stored code of the project
  BEGIN
    pr_monthly_report(c_attack, DATE '2019-02-01', v_count, v_net);
    print_line('ATTACK', 'PR_MONTHLY_REPORT: account', 'ORA-20004', 'no error');
  EXCEPTION
    WHEN OTHERS THEN print_line('ATTACK', 'PR_MONTHLY_REPORT: account', 'ORA-20004', 'ORA' || SQLCODE);
  END;
  BEGIN
    pr_open_trade('ACC-04', 'EURUSD'' OR ''1''=''1', 'BUY', TO_DATE('2020-04-29 12:00', 'YYYY-MM-DD HH24:MI'), 1.08133, v_lots, v_id);
    print_line('ATTACK', 'PR_OPEN_TRADE: currency pair', 'ORA-20006', 'no error');
  EXCEPTION
    WHEN OTHERS THEN print_line('ATTACK', 'PR_OPEN_TRADE: currency pair', 'ORA-20006', 'ORA' || SQLCODE);
  END;

  -- C. PR_LIST_TRADES, the only stored code with dynamic SQL
  print_line('NORMAL', 'PR_LIST_TRADES: sorted by profit, the best trade is first', TO_CHAR(v_best), first_profit('ACC-01', 'profit_usd', 'DESC'));
  print_line('ATTACK', 'PR_LIST_TRADES: account', 'ORA-20004', first_profit(c_attack, 'profit_usd', 'DESC'));
  print_line('ATTACK', 'PR_LIST_TRADES: sort column "profit_usd; DROP TABLE trade"', 'ORA-20040', first_profit('ACC-01', 'profit_usd; DROP TABLE trade', 'DESC'));
  print_line('ATTACK', 'PR_LIST_TRADES: sort column "(SELECT MAX(reason) FROM audit_log)"', 'ORA-20040', first_profit('ACC-01', '(SELECT MAX(reason) FROM audit_log)', 'DESC'));
  print_line('ATTACK', 'PR_LIST_TRADES: direction "DESC, (SELECT 1 FROM dual)"', 'ORA-20040', first_profit('ACC-01', 'profit_usd', 'DESC, (SELECT 1 FROM dual)'));

  SELECT COUNT(*) INTO v_count FROM trade;
  print_line('PROOF', 'the table TRADE is still complete', TO_CHAR(v_all_trades), TO_CHAR(v_count));

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 115, '-'));
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
