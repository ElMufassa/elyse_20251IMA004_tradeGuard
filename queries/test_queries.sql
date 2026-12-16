-- ============================================================
-- Script     : test_queries.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 10: test the loaded data with joins, GROUP BY, subqueries and the three views
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- This script only reads data. Run it after 04_views.sql, because it uses the views.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';
COLUMN title FORMAT A70
COLUMN photo_credit FORMAT A12
COLUMN agency_name FORMAT A12
COLUMN news_month FORMAT A10
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- JOIN 1: articles with their photo credit (outer join keeps articles with no credit, shown first)
SELECT n.article_id, n.publish_date, n.title, NVL(c.agency_name, '(no credit)') AS photo_credit
  FROM news_article n LEFT JOIN photo_credit c ON c.credit_id = n.credit_id
 ORDER BY c.agency_name NULLS FIRST, n.article_id FETCH FIRST 5 ROWS ONLY;

-- JOIN 2: bars with pair, timeframe and the BID close (four tables joined)
SELECT p.pair_code, t.timeframe_code, b.bar_datetime, q.close_price AS bid_close
  FROM price_bar b
  JOIN currency_pair p ON p.pair_id = b.pair_id
  JOIN timeframe t ON t.timeframe_id = b.timeframe_id
  JOIN bar_quote q ON q.bar_id = b.bar_id AND q.side = 'BID'
 ORDER BY b.bar_datetime FETCH FIRST 5 ROWS ONLY;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- GROUP BY 1: number of hourly bars and average bid close per year
SELECT EXTRACT(YEAR FROM b.bar_datetime) AS bar_year, COUNT(*) AS bars, ROUND(AVG(q.close_price), 5) AS avg_bid_close
  FROM price_bar b JOIN bar_quote q ON q.bar_id = b.bar_id AND q.side = 'BID'
 GROUP BY EXTRACT(YEAR FROM b.bar_datetime)
 ORDER BY bar_year;

-- GROUP BY 2 with HAVING: months with more than 100 news articles
SELECT TO_CHAR(publish_date, 'YYYY-MM') AS news_month, COUNT(*) AS articles
  FROM news_article
 GROUP BY TO_CHAR(publish_date, 'YYYY-MM')
HAVING COUNT(*) > 100
 ORDER BY news_month;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- SUBQUERY 1: the five widest days among those whose range (high minus low) is larger than the average daily range
SELECT trade_day, ROUND(day_high - day_low, 5) AS day_range
  FROM vw_daily_price_summary
 WHERE day_high - day_low > (SELECT AVG(day_high - day_low) FROM vw_daily_price_summary)
 ORDER BY day_range DESC FETCH FIRST 5 ROWS ONLY;

-- SUBQUERY 2 (correlated): bars whose bid high is the highest of their own day
SELECT b.bar_datetime, q.high_price
  FROM price_bar b JOIN bar_quote q ON q.bar_id = b.bar_id AND q.side = 'BID'
 WHERE q.high_price = (SELECT MAX(q2.high_price)
                         FROM price_bar b2 JOIN bar_quote q2 ON q2.bar_id = b2.bar_id AND q2.side = 'BID'
                        WHERE TRUNC(b2.bar_datetime) = TRUNC(b.bar_datetime))
   AND b.bar_datetime < DATE '2005-05-06'
 ORDER BY b.bar_datetime;

-- SUBQUERY 3: agencies that credit more than 100 articles
SELECT agency_name FROM photo_credit
 WHERE credit_id IN (SELECT credit_id FROM news_article GROUP BY credit_id HAVING COUNT(*) > 100);

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- THE THREE VIEWS
SELECT * FROM vw_price_bar_report ORDER BY bar_datetime FETCH FIRST 3 ROWS ONLY;
SELECT * FROM vw_daily_price_summary ORDER BY trade_day FETCH FIRST 3 ROWS ONLY;
SELECT article_id, publish_date, title, photo_credit FROM vw_news_readonly ORDER BY article_id FETCH FIRST 3 ROWS ONLY;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
