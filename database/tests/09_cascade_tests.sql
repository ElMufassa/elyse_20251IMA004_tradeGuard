-- ============================================================
-- Script     : 09_cascade_tests.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Task 4: demonstrate ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5.
-- Each demonstration changes data and then ends with ROLLBACK, so the database is unchanged afterwards.

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- A. ON DELETE CASCADE (fk_bar_quote_price_bar): deleting a bar deletes its two quotes
SELECT COUNT(*) AS quotes_of_bar_1_before FROM bar_quote WHERE bar_id = 1;
DELETE FROM price_bar WHERE bar_id = 1;
SELECT COUNT(*) AS quotes_of_bar_1_after FROM bar_quote WHERE bar_id = 1;
ROLLBACK;
SELECT COUNT(*) AS quotes_of_bar_1_after_rollback FROM bar_quote WHERE bar_id = 1;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- B. ON DELETE SET NULL (fk_news_article_photo_credit): deleting an agency keeps its articles, with no credit
SELECT credit_id, agency_name FROM photo_credit ORDER BY credit_id;
SELECT COUNT(*) AS bloomberg_articles
  FROM news_article
 WHERE credit_id = (SELECT credit_id FROM photo_credit WHERE agency_name = 'Bloomberg');
SELECT COUNT(*) AS articles_without_credit_before FROM news_article WHERE credit_id IS NULL;
DELETE FROM photo_credit WHERE agency_name = 'Bloomberg';
SELECT COUNT(*) AS articles_without_credit_after FROM news_article WHERE credit_id IS NULL;
SELECT COUNT(*) AS articles_still_present FROM news_article;
ROLLBACK;
SELECT COUNT(*) AS bloomberg_articles_after_rollback
  FROM news_article
 WHERE credit_id = (SELECT credit_id FROM photo_credit WHERE agency_name = 'Bloomberg');

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- C. NO ACTION (fk_price_bar_currency_pair, fk_price_bar_timeframe, fk_news_article_currency_pair):
--    a parent that still has children cannot be deleted
--    Expected: ORA-02292: child record found. EURUSD has bars and articles, so Oracle names one of the two foreign keys
--    (FK_NEWS_ARTICLE_CURRENCY_PAIR or FK_PRICE_BAR_CURRENCY_PAIR)
DELETE FROM currency_pair WHERE pair_code = 'EURUSD';
--    Expected: ORA-02292: integrity constraint (ELYSE_ADMIN.FK_PRICE_BAR_TIMEFRAME) violated - child record found
DELETE FROM timeframe WHERE timeframe_code = 'H1';
ROLLBACK;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- HOW KEY UPDATES ARE HANDLED (ON UPDATE CASCADE does not exist in Oracle):
-- All parent keys are identity numbers that Oracle generates and that never change, so a parent key is never updated.
-- A descriptive value such as pair_code can be updated in place, because child tables store pair_id, not the code.
-- If a key ever had to change, the safe way is: insert the new parent row, update the child rows to point to it,
-- then delete the old parent row. A deferrable foreign key constraint can also let both changes happen in one transaction.
