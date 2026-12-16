-- ============================================================
-- Script     : 06_clean.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 8: clean the staging data and record how many rows each step changed
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Run this script ONCE and keep the screenshot: a second run finds nothing left to change and prints zeros.
-- The staging columns stay text; types are converted when the data is inserted (07_load_tables.sql).
-- Raw data findings from Phase II that drive the steps: 36,764 hourly rows have prices with floating-point noise,
-- and 83 news titles start with "Forex- " instead of "Forex - ".

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

DECLARE
  v_n NUMBER;
  PROCEDURE log_step(p_step VARCHAR2, p_text VARCHAR2, p_rows NUMBER) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_step, 6) || RPAD(p_text, 78) || LPAD(TO_CHAR(p_rows, 'FM999G999G990'), 9));
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE(RPAD('Step', 6) || RPAD('Cleaning step', 78) || LPAD('Rows', 9));
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 93, '-'));

  -- ===== Hourly prices =====
  UPDATE stg_eurusd_hour
     SET date_txt = TRIM(date_txt), time_txt = TRIM(time_txt),
         bo = TRIM(bo), bh = TRIM(bh), bl = TRIM(bl), bc = TRIM(bc), bch = TRIM(bch),
         ao = TRIM(ao), ah = TRIM(ah), al = TRIM(al), ac = TRIM(ac), ach = TRIM(ach)
   WHERE date_txt <> TRIM(date_txt) OR time_txt <> TRIM(time_txt)
      OR bo <> TRIM(bo) OR bh <> TRIM(bh) OR bl <> TRIM(bl) OR bc <> TRIM(bc) OR bch <> TRIM(bch)
      OR ao <> TRIM(ao) OR ah <> TRIM(ah) OR al <> TRIM(al) OR ac <> TRIM(ac) OR ach <> TRIM(ach);
  log_step('H1', 'hour: trim leading and trailing spaces in all columns', SQL%ROWCOUNT);

  UPDATE stg_eurusd_hour
     SET bo = TO_CHAR(ROUND(TO_NUMBER(bo), 5), 'FM990.00000'), bh = TO_CHAR(ROUND(TO_NUMBER(bh), 5), 'FM990.00000'),
         bl = TO_CHAR(ROUND(TO_NUMBER(bl), 5), 'FM990.00000'), bc = TO_CHAR(ROUND(TO_NUMBER(bc), 5), 'FM990.00000'),
         ao = TO_CHAR(ROUND(TO_NUMBER(ao), 5), 'FM990.00000'), ah = TO_CHAR(ROUND(TO_NUMBER(ah), 5), 'FM990.00000'),
         al = TO_CHAR(ROUND(TO_NUMBER(al), 5), 'FM990.00000'), ac = TO_CHAR(ROUND(TO_NUMBER(ac), 5), 'FM990.00000')
   WHERE TO_NUMBER(bo) <> ROUND(TO_NUMBER(bo), 5) OR TO_NUMBER(bh) <> ROUND(TO_NUMBER(bh), 5)
      OR TO_NUMBER(bl) <> ROUND(TO_NUMBER(bl), 5) OR TO_NUMBER(bc) <> ROUND(TO_NUMBER(bc), 5)
      OR TO_NUMBER(ao) <> ROUND(TO_NUMBER(ao), 5) OR TO_NUMBER(ah) <> ROUND(TO_NUMBER(ah), 5)
      OR TO_NUMBER(al) <> ROUND(TO_NUMBER(al), 5) OR TO_NUMBER(ac) <> ROUND(TO_NUMBER(ac), 5);
  log_step('H2', 'hour: round the 8 price columns to 5 decimals (removes floating-point noise)', SQL%ROWCOUNT);

  DELETE FROM stg_eurusd_hour
   WHERE rowid IN (SELECT rid FROM (SELECT rowid AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY date_txt, time_txt ORDER BY rowid) AS rn
                                      FROM stg_eurusd_hour)
                    WHERE rn > 1);
  log_step('H3', 'hour: delete duplicate bars (same date and time)', SQL%ROWCOUNT);

  SELECT COUNT(*) INTO v_n
    FROM stg_eurusd_hour
   WHERE VALIDATE_CONVERSION(date_txt AS DATE, 'YYYY-MM-DD') = 0
      OR VALIDATE_CONVERSION(time_txt AS DATE, 'HH24:MI') = 0
      OR VALIDATE_CONVERSION(bo AS NUMBER) = 0 OR VALIDATE_CONVERSION(bh AS NUMBER) = 0
      OR VALIDATE_CONVERSION(bl AS NUMBER) = 0 OR VALIDATE_CONVERSION(bc AS NUMBER) = 0
      OR VALIDATE_CONVERSION(ao AS NUMBER) = 0 OR VALIDATE_CONVERSION(ah AS NUMBER) = 0
      OR VALIDATE_CONVERSION(al AS NUMBER) = 0 OR VALIDATE_CONVERSION(ac AS NUMBER) = 0;
  log_step('H4', 'hour: check text can convert to DATE and NUMBER (rows that cannot, must be 0)', v_n);

  -- ===== News =====
  UPDATE stg_eurusd_news
     SET row_no = TRIM(row_no), date_txt = TRIM(date_txt), title = TRIM(title)
   WHERE row_no <> TRIM(row_no) OR date_txt <> TRIM(date_txt) OR title <> TRIM(title);
  log_step('N1', 'news: trim spaces in row number, date and title', SQL%ROWCOUNT);

  UPDATE stg_eurusd_news
     SET article = TRIM(article)
   WHERE DBMS_LOB.COMPARE(article, TRIM(article)) <> 0;
  log_step('N2', 'news: trim spaces at both ends of the article text', SQL%ROWCOUNT);

  UPDATE stg_eurusd_news
     SET article = REPLACE(article, CHR(13), '')
   WHERE INSTR(article, CHR(13)) > 0;
  log_step('N3', 'news: remove carriage-return characters from the article text', SQL%ROWCOUNT);

  UPDATE stg_eurusd_news
     SET title = REGEXP_REPLACE(title, '^Forex-\s*', 'Forex - ')
   WHERE REGEXP_LIKE(title, '^Forex-');
  log_step('N4', 'news: merge the spelling variant "Forex- " into "Forex - " in titles', SQL%ROWCOUNT);

  -- The first 1000 characters are compared (a text of 1000 characters always fits in the 4000-byte limit of a SQL string).
  DELETE FROM stg_eurusd_news
   WHERE rowid IN (SELECT rid FROM (SELECT rowid AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY date_txt, title, DBMS_LOB.SUBSTR(article, 1000, 1) ORDER BY rowid) AS rn
                                      FROM stg_eurusd_news)
                    WHERE rn > 1);
  log_step('N5', 'news: delete duplicate articles (same date, title and first 1000 characters of text)', SQL%ROWCOUNT);

  SELECT COUNT(*) INTO v_n FROM stg_eurusd_news WHERE VALIDATE_CONVERSION(date_txt AS DATE, 'YYYY-MM-DD') = 0;
  log_step('N6', 'news: check dates convert to DATE (rows that cannot, must be 0)', v_n);

  SELECT COUNT(*) INTO v_n FROM (SELECT date_txt, title FROM stg_eurusd_news GROUP BY date_txt, title HAVING COUNT(*) > 1);
  log_step('INFO', 'news: titles repeated on the same date with different text (kept, they are different articles)', v_n);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 93, '-'));
  SELECT COUNT(*) INTO v_n FROM stg_eurusd_hour;
  log_step('', 'rows left in stg_eurusd_hour', v_n);
  SELECT COUNT(*) INTO v_n FROM stg_eurusd_news;
  log_step('', 'rows left in stg_eurusd_news', v_n);
END;
/
