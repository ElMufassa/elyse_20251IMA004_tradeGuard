-- ============================================================
-- Script     : 01_create_tables.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Create the six tables in the data tablespace (parents before children)
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB gi_20251ima004_elyse_trade_db (SQL Developer connection Elyse_PDB), press F5.

SET ECHO ON

-- Parent tables first
CREATE TABLE currency_pair (
  pair_id         NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_currency_pair_pair_id NOT NULL,
  pair_code       VARCHAR2(10)  CONSTRAINT nn_currency_pair_pair_code NOT NULL,
  base_currency   CHAR(3)       CONSTRAINT nn_currency_pair_base_curr NOT NULL,
  quote_currency  CHAR(3)       CONSTRAINT nn_currency_pair_quote_curr NOT NULL,
  is_active       CHAR(1) DEFAULT 'Y' CONSTRAINT nn_currency_pair_is_active NOT NULL
) TABLESPACE tradeguard_data;

CREATE TABLE timeframe (
  timeframe_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_timeframe_timeframe_id NOT NULL,
  timeframe_code    VARCHAR2(10) CONSTRAINT nn_timeframe_timeframe_code NOT NULL,
  duration_minutes  NUMBER(6)    CONSTRAINT nn_timeframe_duration NOT NULL
) TABLESPACE tradeguard_data;

CREATE TABLE photo_credit (
  credit_id    NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_photo_credit_credit_id NOT NULL,
  agency_name  VARCHAR2(50) CONSTRAINT nn_photo_credit_agency_name NOT NULL
) TABLESPACE tradeguard_data;

-- Child tables
CREATE TABLE price_bar (
  bar_id        NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_price_bar_bar_id NOT NULL,
  pair_id       NUMBER(10) CONSTRAINT nn_price_bar_pair_id NOT NULL,
  timeframe_id  NUMBER(10) CONSTRAINT nn_price_bar_timeframe_id NOT NULL,
  bar_datetime  DATE       CONSTRAINT nn_price_bar_bar_datetime NOT NULL
) TABLESPACE tradeguard_data;

CREATE TABLE bar_quote (
  bar_id       NUMBER(10)   CONSTRAINT nn_bar_quote_bar_id NOT NULL,
  side         VARCHAR2(3)  CONSTRAINT nn_bar_quote_side NOT NULL,
  open_price   NUMBER(10,5) CONSTRAINT nn_bar_quote_open_price NOT NULL,
  high_price   NUMBER(10,5) CONSTRAINT nn_bar_quote_high_price NOT NULL,
  low_price    NUMBER(10,5) CONSTRAINT nn_bar_quote_low_price NOT NULL,
  close_price  NUMBER(10,5) CONSTRAINT nn_bar_quote_close_price NOT NULL
) TABLESPACE tradeguard_data;

CREATE TABLE news_article (
  article_id     NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_news_article_article_id NOT NULL,
  pair_id        NUMBER(10)     CONSTRAINT nn_news_article_pair_id NOT NULL,
  credit_id      NUMBER(10),
  publish_date   DATE           CONSTRAINT nn_news_article_publish_date NOT NULL,
  title          VARCHAR2(200)  CONSTRAINT nn_news_article_title NOT NULL,
  photo_caption  VARCHAR2(1000),
  body_text      CLOB           CONSTRAINT nn_news_article_body_text NOT NULL,
  loaded_at      TIMESTAMP(0) DEFAULT SYSTIMESTAMP CONSTRAINT nn_news_article_loaded_at NOT NULL
) TABLESPACE tradeguard_data;

SELECT table_name, tablespace_name FROM user_tables ORDER BY table_name;
