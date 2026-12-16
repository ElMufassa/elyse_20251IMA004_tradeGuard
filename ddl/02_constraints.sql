-- ============================================================
-- Script     : 02_constraints.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Add all named constraints (PK, UNIQUE, CHECK, FOREIGN KEY) and show their status
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB gi_20251ima004_elyse_trade_db (SQL Developer connection Elyse_PDB), press F5.

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN constraint_name FORMAT A34
COLUMN table_name FORMAT A16
COLUMN delete_rule FORMAT A10

-- CURRENCY_PAIR
ALTER TABLE currency_pair ADD CONSTRAINT pk_currency_pair PRIMARY KEY (pair_id) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE currency_pair ADD CONSTRAINT uq_currency_pair_pair_code UNIQUE (pair_code) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE currency_pair ADD CONSTRAINT ck_currency_pair_currencies CHECK (base_currency <> quote_currency);
ALTER TABLE currency_pair ADD CONSTRAINT ck_currency_pair_pair_code CHECK (pair_code = base_currency || quote_currency);
ALTER TABLE currency_pair ADD CONSTRAINT ck_currency_pair_is_active CHECK (is_active IN ('Y', 'N'));

-- TIMEFRAME
ALTER TABLE timeframe ADD CONSTRAINT pk_timeframe PRIMARY KEY (timeframe_id) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE timeframe ADD CONSTRAINT uq_timeframe_timeframe_code UNIQUE (timeframe_code) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE timeframe ADD CONSTRAINT ck_timeframe_duration_minutes CHECK (duration_minutes > 0);

-- PHOTO_CREDIT
ALTER TABLE photo_credit ADD CONSTRAINT pk_photo_credit PRIMARY KEY (credit_id) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE photo_credit ADD CONSTRAINT uq_photo_credit_agency_name UNIQUE (agency_name) USING INDEX TABLESPACE tradeguard_idx;

-- PRICE_BAR
ALTER TABLE price_bar ADD CONSTRAINT pk_price_bar PRIMARY KEY (bar_id) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE price_bar ADD CONSTRAINT uq_price_bar_pair_tf_time UNIQUE (pair_id, timeframe_id, bar_datetime) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE price_bar ADD CONSTRAINT ck_price_bar_bar_datetime CHECK (bar_datetime >= DATE '2000-01-01');
ALTER TABLE price_bar ADD CONSTRAINT fk_price_bar_currency_pair FOREIGN KEY (pair_id) REFERENCES currency_pair (pair_id);
ALTER TABLE price_bar ADD CONSTRAINT fk_price_bar_timeframe FOREIGN KEY (timeframe_id) REFERENCES timeframe (timeframe_id);

-- BAR_QUOTE
ALTER TABLE bar_quote ADD CONSTRAINT pk_bar_quote PRIMARY KEY (bar_id, side) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE bar_quote ADD CONSTRAINT ck_bar_quote_side CHECK (side IN ('BID', 'ASK'));
ALTER TABLE bar_quote ADD CONSTRAINT ck_bar_quote_prices_positive CHECK (open_price > 0 AND high_price > 0 AND low_price > 0 AND close_price > 0);
ALTER TABLE bar_quote ADD CONSTRAINT ck_bar_quote_high_low CHECK (high_price >= low_price);
ALTER TABLE bar_quote ADD CONSTRAINT ck_bar_quote_open_range CHECK (open_price BETWEEN low_price AND high_price);
ALTER TABLE bar_quote ADD CONSTRAINT ck_bar_quote_close_range CHECK (close_price BETWEEN low_price AND high_price);
ALTER TABLE bar_quote ADD CONSTRAINT fk_bar_quote_price_bar FOREIGN KEY (bar_id) REFERENCES price_bar (bar_id) ON DELETE CASCADE;

-- NEWS_ARTICLE
ALTER TABLE news_article ADD CONSTRAINT pk_news_article PRIMARY KEY (article_id) USING INDEX TABLESPACE tradeguard_idx;
ALTER TABLE news_article ADD CONSTRAINT ck_news_article_publish_date CHECK (publish_date >= DATE '2000-01-01');
ALTER TABLE news_article ADD CONSTRAINT ck_news_article_title CHECK (LENGTH(TRIM(title)) > 0);
ALTER TABLE news_article ADD CONSTRAINT fk_news_article_currency_pair FOREIGN KEY (pair_id) REFERENCES currency_pair (pair_id);
ALTER TABLE news_article ADD CONSTRAINT fk_news_article_photo_credit FOREIGN KEY (credit_id) REFERENCES photo_credit (credit_id) ON DELETE SET NULL;

-- Status of every constraint (they must all be ENABLED and VALIDATED)
SELECT constraint_name,
       DECODE(constraint_type, 'P', 'PRIMARY KEY', 'U', 'UNIQUE', 'R', 'FOREIGN KEY', 'C', 'CHECK / NOT NULL') AS constraint_type,
       table_name, delete_rule, status, validated
FROM user_constraints
ORDER BY table_name, constraint_type, constraint_name;
