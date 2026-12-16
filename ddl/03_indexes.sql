-- ============================================================
-- Script     : 03_indexes.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Create indexes for foreign keys and frequent searches, stored in the index tablespace
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB gi_20251ima004_elyse_trade_db (SQL Developer connection Elyse_PDB), press F5.

SET ECHO ON
SET LINESIZE 200
COLUMN index_name FORMAT A34
COLUMN table_name FORMAT A16
COLUMN tablespace_name FORMAT A16

-- Foreign key columns.
-- fk_price_bar_currency_pair (pair_id) is served by uq_price_bar_pair_tf_time, whose first column is pair_id.
-- fk_bar_quote_price_bar (bar_id) is served by pk_bar_quote, whose first column is bar_id.
CREATE INDEX idx_price_bar_timeframe_id ON price_bar (timeframe_id) TABLESPACE tradeguard_idx;
CREATE INDEX idx_news_article_pair_id ON news_article (pair_id) TABLESPACE tradeguard_idx;
CREATE INDEX idx_news_article_credit_id ON news_article (credit_id) TABLESPACE tradeguard_idx;

-- Frequently searched columns
CREATE INDEX idx_price_bar_bar_datetime ON price_bar (bar_datetime) TABLESPACE tradeguard_idx;
CREATE INDEX idx_news_article_publish_date ON news_article (publish_date) TABLESPACE tradeguard_idx;

-- Composite index: news of one pair in a date range
CREATE INDEX idx_news_article_pair_date ON news_article (pair_id, publish_date) TABLESPACE tradeguard_idx;

-- Function-based index: daily summaries group bars by calendar day
CREATE INDEX idx_price_bar_bar_day ON price_bar (TRUNC(bar_datetime)) TABLESPACE tradeguard_idx;

-- Unique function-based index: stops the same agency being stored twice with different capitals
CREATE UNIQUE INDEX uq_photo_credit_agency_upper ON photo_credit (UPPER(agency_name)) TABLESPACE tradeguard_idx;

SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes
ORDER BY table_name, index_name;
