-- ============================================================
-- Script     : 10_validation.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 10: compare row counts, find orphan rows, confirm constraints are ENABLED and VALIDATED
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14
COLUMN comparison FORMAT A48
COLUMN check_name FORMAT A58
COLUMN status FORMAT A10
COLUMN validated FORMAT A12

-- 1. Row counts: staging against the final tables
--    No row is lost. bar_quote holds two rows per bar (BID and ASK), so it has twice the staging rows.
--    The change columns BCh and ACh are not loaded because they equal close minus open.
SELECT 'hour staging -> price_bar' AS comparison,
       (SELECT COUNT(*) FROM stg_eurusd_hour) AS source_rows,
       (SELECT COUNT(*) FROM price_bar) AS table_rows,
       (SELECT COUNT(*) FROM stg_eurusd_hour) - (SELECT COUNT(*) FROM price_bar) AS difference
  FROM dual
UNION ALL
SELECT 'hour staging x 2 sides -> bar_quote',
       (SELECT COUNT(*) FROM stg_eurusd_hour) * 2,
       (SELECT COUNT(*) FROM bar_quote),
       (SELECT COUNT(*) FROM stg_eurusd_hour) * 2 - (SELECT COUNT(*) FROM bar_quote)
  FROM dual
UNION ALL
SELECT 'news staging -> news_article',
       (SELECT COUNT(*) FROM stg_eurusd_news),
       (SELECT COUNT(*) FROM news_article),
       (SELECT COUNT(*) FROM stg_eurusd_news) - (SELECT COUNT(*) FROM news_article)
  FROM dual;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 2. Orphan rows: a child row without its parent (all must be 0)
SELECT 'price_bar without a currency_pair' AS check_name, COUNT(*) AS orphan_rows
  FROM price_bar c WHERE NOT EXISTS (SELECT 1 FROM currency_pair p WHERE p.pair_id = c.pair_id)
UNION ALL
SELECT 'price_bar without a timeframe', COUNT(*)
  FROM price_bar c WHERE NOT EXISTS (SELECT 1 FROM timeframe p WHERE p.timeframe_id = c.timeframe_id)
UNION ALL
SELECT 'bar_quote without a price_bar', COUNT(*)
  FROM bar_quote c WHERE NOT EXISTS (SELECT 1 FROM price_bar p WHERE p.bar_id = c.bar_id)
UNION ALL
SELECT 'news_article without a currency_pair', COUNT(*)
  FROM news_article c WHERE NOT EXISTS (SELECT 1 FROM currency_pair p WHERE p.pair_id = c.pair_id)
UNION ALL
SELECT 'news_article with a credit_id that does not exist', COUNT(*)
  FROM news_article c WHERE c.credit_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM photo_credit p WHERE p.credit_id = c.credit_id);

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 3. Constraint status: every constraint must be ENABLED and VALIDATED
SELECT status, validated, COUNT(*) AS constraint_count
  FROM user_constraints
 WHERE table_name IN ('CURRENCY_PAIR', 'TIMEFRAME', 'PHOTO_CREDIT', 'PRICE_BAR', 'BAR_QUOTE', 'NEWS_ARTICLE')
 GROUP BY status, validated;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 4. Business rules in the loaded data (all must be 0)
SELECT 'bars that do not have exactly 2 quotes' AS check_name, COUNT(*) AS bad_rows
  FROM (SELECT bar_id FROM bar_quote GROUP BY bar_id HAVING COUNT(*) <> 2)
UNION ALL
SELECT 'bars without any quote', COUNT(*)
  FROM price_bar b WHERE NOT EXISTS (SELECT 1 FROM bar_quote q WHERE q.bar_id = b.bar_id)
UNION ALL
SELECT 'bars where the ASK close is below the BID close', COUNT(*)
  FROM bar_quote a JOIN bar_quote b ON a.bar_id = b.bar_id AND a.side = 'ASK' AND b.side = 'BID'
 WHERE a.close_price < b.close_price;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 5. Joins, GROUP BY and subqueries (see also the queries folder)
-- Join: the first three bars with their bid and ask close
SELECT b.bar_datetime, bid.close_price AS bid_close, ask.close_price AS ask_close
  FROM price_bar b
  JOIN bar_quote bid ON bid.bar_id = b.bar_id AND bid.side = 'BID'
  JOIN bar_quote ask ON ask.bar_id = b.bar_id AND ask.side = 'ASK'
 ORDER BY b.bar_datetime
 FETCH FIRST 3 ROWS ONLY;

-- GROUP BY: news articles per year and credit
SELECT EXTRACT(YEAR FROM n.publish_date) AS news_year,
       NVL(c.agency_name, '(no credit)') AS photo_credit,
       COUNT(*) AS articles
  FROM news_article n
  LEFT JOIN photo_credit c ON c.credit_id = n.credit_id
 GROUP BY EXTRACT(YEAR FROM n.publish_date), NVL(c.agency_name, '(no credit)')
 ORDER BY news_year, photo_credit;

-- Subquery: the bar with the highest BID high price
SELECT b.bar_datetime, q.high_price
  FROM price_bar b
  JOIN bar_quote q ON q.bar_id = b.bar_id AND q.side = 'BID'
 WHERE q.high_price = (SELECT MAX(high_price) FROM bar_quote WHERE side = 'BID');

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
