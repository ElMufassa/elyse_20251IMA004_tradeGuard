-- ============================================================
-- Script     : 04_views.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 6: three views (reporting, summary, protected read-only) and a query on each
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN title FORMAT A70
COLUMN photo_credit FORMAT A12
COLUMN view_name FORMAT A30
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';

-- 1. REPORTING VIEW: joins four tables into one readable row per bar, with the bid and ask side by side
--    Why: the data is stored as two quote rows per bar (3NF); analysts want one line per hour.
CREATE OR REPLACE VIEW vw_price_bar_report AS
SELECT b.bar_id,
       p.pair_code,
       t.timeframe_code,
       b.bar_datetime,
       bid.open_price  AS bid_open,
       bid.high_price  AS bid_high,
       bid.low_price   AS bid_low,
       bid.close_price AS bid_close,
       ask.open_price  AS ask_open,
       ask.high_price  AS ask_high,
       ask.low_price   AS ask_low,
       ask.close_price AS ask_close,
       ask.close_price - bid.close_price AS close_spread
  FROM price_bar b
  JOIN currency_pair p ON p.pair_id = b.pair_id
  JOIN timeframe t ON t.timeframe_id = b.timeframe_id
  JOIN bar_quote bid ON bid.bar_id = b.bar_id AND bid.side = 'BID'
  JOIN bar_quote ask ON ask.bar_id = b.bar_id AND ask.side = 'ASK';

SELECT * FROM vw_price_bar_report ORDER BY bar_datetime FETCH FIRST 5 ROWS ONLY;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 2. SUMMARY VIEW (GROUP BY): one row per pair and trading day, with open, high, low, close and number of bars
--    Why: daily figures are what traders compare; this saves rewriting the GROUP BY each time.
--    The function-based index idx_price_bar_bar_day on TRUNC(bar_datetime) helps when one day is searched.
CREATE OR REPLACE VIEW vw_daily_price_summary AS
SELECT p.pair_code,
       TRUNC(b.bar_datetime) AS trade_day,
       COUNT(*) AS bar_count,
       MAX(q.open_price) KEEP (DENSE_RANK FIRST ORDER BY b.bar_datetime) AS day_open,
       MAX(q.high_price) AS day_high,
       MIN(q.low_price) AS day_low,
       MAX(q.close_price) KEEP (DENSE_RANK LAST ORDER BY b.bar_datetime) AS day_close
  FROM price_bar b
  JOIN currency_pair p ON p.pair_id = b.pair_id
  JOIN bar_quote q ON q.bar_id = b.bar_id AND q.side = 'BID'
 GROUP BY p.pair_code, TRUNC(b.bar_datetime);

SELECT * FROM vw_daily_price_summary ORDER BY trade_day FETCH FIRST 5 ROWS ONLY;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 3. PROTECTED VIEW, WITH READ ONLY: news with the photo credit and the start of the text
--    I chose WITH READ ONLY (not WITH CHECK OPTION) because this view joins two tables and is only for reading:
--    the news history must never be changed through a report view.
CREATE OR REPLACE VIEW vw_news_readonly AS
SELECT n.article_id,
       n.publish_date,
       n.title,
       NVL(c.agency_name, '(no credit)') AS photo_credit,
       DBMS_LOB.SUBSTR(n.body_text, 200, 1) AS body_start
  FROM news_article n
  LEFT JOIN photo_credit c ON c.credit_id = n.credit_id
  WITH READ ONLY;

SELECT article_id, publish_date, title, photo_credit FROM vw_news_readonly ORDER BY article_id FETCH FIRST 5 ROWS ONLY;

-- Proof that the protected view cannot be changed (expected: ORA-42399: cannot perform a DML operation on a read-only view)
UPDATE vw_news_readonly SET title = 'Changed' WHERE article_id = 1;

-- The views in the schema
SELECT view_name FROM user_views ORDER BY view_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
