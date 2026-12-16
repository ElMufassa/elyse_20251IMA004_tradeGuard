-- ============================================================
-- Script     : queries/index_plan_demo.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 5: execution plan of one query before and after the function-based index
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- The query: all bars of one calendar day, written with TRUNC(bar_datetime).
-- Step A drops the index and shows the plan (expected: TABLE ACCESS FULL on PRICE_BAR).
-- Step B recreates the index in the index tablespace and shows the plan again (expected: INDEX RANGE SCAN).
-- The script ends with the index back in place, exactly as created in 03_indexes.sql.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

-- STEP A: BEFORE (no index on TRUNC(bar_datetime))
DROP INDEX idx_price_bar_bar_day;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'PRICE_BAR');
EXPLAIN PLAN SET STATEMENT_ID = 'before_index' FOR
  SELECT bar_id, bar_datetime FROM price_bar WHERE TRUNC(bar_datetime) = DATE '2005-05-04';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before_index', 'BASIC +COST +ROWS'));

-- STEP B: AFTER (function-based index created)
CREATE INDEX idx_price_bar_bar_day ON price_bar (TRUNC(bar_datetime)) TABLESPACE tradeguard_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'PRICE_BAR', CASCADE => TRUE);
EXPLAIN PLAN SET STATEMENT_ID = 'after_index' FOR
  SELECT bar_id, bar_datetime FROM price_bar WHERE TRUNC(bar_datetime) = DATE '2005-05-04';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after_index', 'BASIC +COST +ROWS'));

-- The index is back:
SELECT index_name, tablespace_name FROM user_indexes WHERE index_name = 'IDX_PRICE_BAR_BAR_DAY';
