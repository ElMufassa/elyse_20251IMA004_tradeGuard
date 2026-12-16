-- ============================================================
-- Script     : 07_load_tables.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 9: move the cleaned staging data into the six tables, parents first
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run ONCE. To load again, drop the six tables and run 01_create_tables.sql, 02_constraints.sql and this script,
-- so that the identity numbers start at 1 again (the tests use bar_id 1 and pair_id 1). Then run 03 and 04.

SET ECHO ON
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

-- 1. Parent tables
-- The pair and the timeframe are implied by the file name eurusd_hour.csv (EUR/USD, one hour).
INSERT INTO currency_pair (pair_code, base_currency, quote_currency) VALUES ('EURUSD', 'EUR', 'USD');
INSERT INTO timeframe (timeframe_code, duration_minutes) VALUES ('H1', 60);

-- The agency names come from the "(c) Agency." line at the start of the articles.
INSERT INTO photo_credit (agency_name)
SELECT DISTINCT REGEXP_SUBSTR(DBMS_LOB.SUBSTR(article, 500, 1), '^' || UNISTR('\00A9') || '\s*([^.]+)\.', 1, 1, NULL, 1)
  FROM stg_eurusd_news
 WHERE DBMS_LOB.SUBSTR(article, 1, 1) = UNISTR('\00A9');

-- 2. Child tables: price bars, then their bid and ask quotes
INSERT INTO price_bar (pair_id, timeframe_id, bar_datetime)
SELECT p.pair_id, t.timeframe_id, TO_DATE(s.date_txt || ' ' || s.time_txt, 'YYYY-MM-DD HH24:MI')
  FROM stg_eurusd_hour s
 CROSS JOIN currency_pair p
 CROSS JOIN timeframe t
 WHERE p.pair_code = 'EURUSD' AND t.timeframe_code = 'H1'
 ORDER BY TO_DATE(s.date_txt || ' ' || s.time_txt, 'YYYY-MM-DD HH24:MI');

INSERT INTO bar_quote (bar_id, side, open_price, high_price, low_price, close_price)
SELECT b.bar_id, 'BID', TO_NUMBER(s.bo), TO_NUMBER(s.bh), TO_NUMBER(s.bl), TO_NUMBER(s.bc)
  FROM stg_eurusd_hour s
  JOIN price_bar b ON b.bar_datetime = TO_DATE(s.date_txt || ' ' || s.time_txt, 'YYYY-MM-DD HH24:MI');

INSERT INTO bar_quote (bar_id, side, open_price, high_price, low_price, close_price)
SELECT b.bar_id, 'ASK', TO_NUMBER(s.ao), TO_NUMBER(s.ah), TO_NUMBER(s.al), TO_NUMBER(s.ac)
  FROM stg_eurusd_hour s
  JOIN price_bar b ON b.bar_datetime = TO_DATE(s.date_txt || ' ' || s.time_txt, 'YYYY-MM-DD HH24:MI');

-- 3. News: split the article into photo credit, caption and body text
INSERT INTO news_article (pair_id, credit_id, publish_date, title, photo_caption, body_text)
SELECT p.pair_id,
       c.credit_id,
       TO_DATE(x.date_txt, 'YYYY-MM-DD'),
       x.title,
       x.caption,
       x.body_text
  FROM (SELECT s.date_txt,
               s.title,
               REGEXP_SUBSTR(s.first_line, '^' || UNISTR('\00A9') || '\s*([^.]+)\.', 1, 1, NULL, 1) AS agency,
               CASE WHEN s.first_line LIKE UNISTR('\00A9') || '%'
                    THEN NULLIF(TRIM(REGEXP_REPLACE(s.first_line, '^' || UNISTR('\00A9') || '\s*[^.]+\.', '')), '')
               END AS caption,
               CASE WHEN s.first_line LIKE UNISTR('\00A9') || '%' AND INSTR(s.article, CHR(10)) > 0
                    THEN SUBSTR(s.article, INSTR(s.article, CHR(10)) + 1)
                    ELSE s.article
               END AS body_text
          FROM (SELECT d.*, REGEXP_SUBSTR(DBMS_LOB.SUBSTR(d.article, 2000, 1), '^[^' || CHR(10) || ']*') AS first_line
                  FROM stg_eurusd_news d) s) x
 CROSS JOIN currency_pair p
  LEFT JOIN photo_credit c ON UPPER(c.agency_name) = UPPER(x.agency)
 WHERE p.pair_code = 'EURUSD';

COMMIT;

-- 4. Row counts after loading
SELECT 'CURRENCY_PAIR' AS table_name, COUNT(*) AS row_count FROM currency_pair
UNION ALL SELECT 'TIMEFRAME', COUNT(*) FROM timeframe
UNION ALL SELECT 'PHOTO_CREDIT', COUNT(*) FROM photo_credit
UNION ALL SELECT 'PRICE_BAR', COUNT(*) FROM price_bar
UNION ALL SELECT 'BAR_QUOTE', COUNT(*) FROM bar_quote
UNION ALL SELECT 'NEWS_ARTICLE', COUNT(*) FROM news_article;
