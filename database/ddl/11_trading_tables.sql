-- ============================================================
-- Script     : 11_trading_tables.sql
-- Student    : MUGISHA Elyse
-- Student ID : 20251IMA004
-- Group      : GROUP I
-- Project    : TradeGuard (forex trade journal and risk monitor)
-- Purpose    : Create the six trading tables that the Phase V procedures and risk rules work on
-- ============================================================
-- Run as ELYSE_ADMIN inside the PDB (SQL Developer connection Elyse_PDB), press F5. Run ONCE, after scripts 01 to 10.
-- The six Phase IV tables are not changed: the new tables only point to CURRENCY_PAIR.
-- To start again, drop the tables in this order:
--   DROP TABLE trade PURGE; DROP TABLE risk_rule PURGE; DROP TABLE trading_account PURGE;
--   DROP TABLE trader PURGE; DROP TABLE strategy PURGE; DROP TABLE pair_spec PURGE;

SET ECHO ON
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN table_name FORMAT A18
COLUMN constraint_name FORMAT A34
COLUMN index_name FORMAT A34
COLUMN pdb_name FORMAT A32
COLUMN db_user FORMAT A14

-- 1. PAIR_SPEC: how a pair is traded (one row per pair)
--    Why: pip size and contract size are trading facts. Kept in a table, they are never written inside the code.
CREATE TABLE pair_spec (
  pair_id        NUMBER(10)   CONSTRAINT nn_pair_spec_pair_id NOT NULL,
  pip_size       NUMBER(7,5)  CONSTRAINT nn_pair_spec_pip_size NOT NULL,
  contract_size  NUMBER(10)   DEFAULT 100000 CONSTRAINT nn_pair_spec_contract_size NOT NULL,
  CONSTRAINT pk_pair_spec PRIMARY KEY (pair_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT fk_pair_spec_currency_pair FOREIGN KEY (pair_id) REFERENCES currency_pair (pair_id) ON DELETE CASCADE,
  CONSTRAINT ck_pair_spec_pip_size CHECK (pip_size > 0),
  CONSTRAINT ck_pair_spec_contract_size CHECK (contract_size > 0)
) TABLESPACE tradeguard_data;

-- 2. TRADER: a person who trades, known only by an alias (no personal data)
CREATE TABLE trader (
  trader_id         NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_trader_trader_id NOT NULL,
  alias             VARCHAR2(30) CONSTRAINT nn_trader_alias NOT NULL,
  experience_level  VARCHAR2(12) DEFAULT 'BEGINNER' CONSTRAINT nn_trader_experience_level NOT NULL,
  CONSTRAINT pk_trader PRIMARY KEY (trader_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT uq_trader_alias UNIQUE (alias) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT ck_trader_experience_level CHECK (experience_level IN ('BEGINNER', 'INTERMEDIATE', 'ADVANCED'))
) TABLESPACE tradeguard_data;

-- 3. STRATEGY: a named way of deciding when to trade
CREATE TABLE strategy (
  strategy_id    NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_strategy_strategy_id NOT NULL,
  strategy_name  VARCHAR2(40)  CONSTRAINT nn_strategy_strategy_name NOT NULL,
  description    VARCHAR2(200) CONSTRAINT nn_strategy_description NOT NULL,
  CONSTRAINT pk_strategy PRIMARY KEY (strategy_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT uq_strategy_strategy_name UNIQUE (strategy_name) USING INDEX TABLESPACE tradeguard_idx
) TABLESPACE tradeguard_data;

-- 4. TRADING_ACCOUNT: money a trader uses, in US dollars
--    current_balance could be calculated from the trades. It is stored on purpose so that the risk check is fast;
--    only the procedures may change it, and a validation query proves it always equals opening balance + profits.
CREATE TABLE trading_account (
  account_id       NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_trading_account_account_id NOT NULL,
  trader_id        NUMBER(10)    CONSTRAINT nn_trading_account_trader_id NOT NULL,
  account_code     VARCHAR2(10)  CONSTRAINT nn_trading_account_code NOT NULL,
  opening_balance  NUMBER(12,2)  CONSTRAINT nn_trading_account_opening NOT NULL,
  current_balance  NUMBER(12,2)  CONSTRAINT nn_trading_account_current NOT NULL,
  account_status   VARCHAR2(10)  DEFAULT 'ACTIVE' CONSTRAINT nn_trading_account_status NOT NULL,
  opened_on        DATE          CONSTRAINT nn_trading_account_opened_on NOT NULL,
  CONSTRAINT pk_trading_account PRIMARY KEY (account_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT uq_trading_account_code UNIQUE (account_code) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT fk_trading_account_trader FOREIGN KEY (trader_id) REFERENCES trader (trader_id),
  CONSTRAINT ck_trading_account_opening CHECK (opening_balance > 0),
  CONSTRAINT ck_trading_account_current CHECK (current_balance >= 0),
  CONSTRAINT ck_trading_account_status CHECK (account_status IN ('ACTIVE', 'SUSPENDED', 'CLOSED'))
) TABLESPACE tradeguard_data;

-- 5. RISK_RULE: the limits of one account (exactly one row per account, so account_id is also the primary key)
CREATE TABLE risk_rule (
  account_id          NUMBER(10)   CONSTRAINT nn_risk_rule_account_id NOT NULL,
  max_risk_pct        NUMBER(5,2)  DEFAULT 1 CONSTRAINT nn_risk_rule_max_risk_pct NOT NULL,
  max_daily_loss_pct  NUMBER(5,2)  DEFAULT 3 CONSTRAINT nn_risk_rule_max_daily_loss NOT NULL,
  CONSTRAINT pk_risk_rule PRIMARY KEY (account_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT fk_risk_rule_trading_account FOREIGN KEY (account_id) REFERENCES trading_account (account_id) ON DELETE CASCADE,
  CONSTRAINT ck_risk_rule_max_risk_pct CHECK (max_risk_pct > 0 AND max_risk_pct <= 10),
  CONSTRAINT ck_risk_rule_max_daily_loss CHECK (max_daily_loss_pct >= max_risk_pct AND max_daily_loss_pct <= 50)
) TABLESPACE tradeguard_data;

-- 6. TRADE: one trade, open or closed. The stop-loss is mandatory: this is the main rule of TradeGuard.
--    profit_usd is stored when the trade closes, because it is a historical fact that must not change later.
CREATE TABLE trade (
  trade_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_trade_trade_id NOT NULL,
  account_id    NUMBER(10)    CONSTRAINT nn_trade_account_id NOT NULL,
  pair_id       NUMBER(10)    CONSTRAINT nn_trade_pair_id NOT NULL,
  strategy_id   NUMBER(10),
  side          VARCHAR2(4)   CONSTRAINT nn_trade_side NOT NULL,
  lots          NUMBER(8,2)   CONSTRAINT nn_trade_lots NOT NULL,
  opened_at     DATE          CONSTRAINT nn_trade_opened_at NOT NULL,
  entry_price   NUMBER(10,5)  CONSTRAINT nn_trade_entry_price NOT NULL,
  stop_loss     NUMBER(10,5)  CONSTRAINT nn_trade_stop_loss NOT NULL,
  take_profit   NUMBER(10,5),
  trade_status  VARCHAR2(6)   DEFAULT 'OPEN' CONSTRAINT nn_trade_trade_status NOT NULL,
  closed_at     DATE,
  exit_price    NUMBER(10,5),
  profit_usd    NUMBER(12,2),
  CONSTRAINT pk_trade PRIMARY KEY (trade_id) USING INDEX TABLESPACE tradeguard_idx,
  CONSTRAINT fk_trade_trading_account FOREIGN KEY (account_id) REFERENCES trading_account (account_id),
  CONSTRAINT fk_trade_currency_pair FOREIGN KEY (pair_id) REFERENCES currency_pair (pair_id),
  CONSTRAINT fk_trade_strategy FOREIGN KEY (strategy_id) REFERENCES strategy (strategy_id) ON DELETE SET NULL,
  CONSTRAINT ck_trade_side CHECK (side IN ('BUY', 'SELL')),
  CONSTRAINT ck_trade_lots CHECK (lots >= 0.01),
  CONSTRAINT ck_trade_entry_price CHECK (entry_price > 0),
  -- a BUY loses when the price falls, so its stop is below the entry. A SELL is the opposite
  CONSTRAINT ck_trade_stop_loss CHECK ((side = 'BUY' AND stop_loss < entry_price) OR (side = 'SELL' AND stop_loss > entry_price)),
  CONSTRAINT ck_trade_take_profit CHECK (take_profit IS NULL OR (side = 'BUY' AND take_profit > entry_price) OR (side = 'SELL' AND take_profit < entry_price)),
  -- an open trade has no result yet, a closed trade has a complete one
  CONSTRAINT ck_trade_trade_status CHECK (
       (trade_status = 'OPEN' AND closed_at IS NULL AND exit_price IS NULL AND profit_usd IS NULL)
    OR (trade_status = 'CLOSED' AND closed_at IS NOT NULL AND exit_price IS NOT NULL AND profit_usd IS NOT NULL AND closed_at >= opened_at))
) TABLESPACE tradeguard_data;

-- 7. Indexes on the foreign keys (PAIR_SPEC and RISK_RULE are already served by their primary keys)
CREATE INDEX idx_trading_account_trader_id ON trading_account (trader_id) TABLESPACE tradeguard_idx;
CREATE INDEX idx_trade_pair_id ON trade (pair_id) TABLESPACE tradeguard_idx;
CREATE INDEX idx_trade_strategy_id ON trade (strategy_id) TABLESPACE tradeguard_idx;
-- account_id first: serves the foreign key and the search "trades of one account closed on one day"
CREATE INDEX idx_trade_account_closed ON trade (account_id, closed_at) TABLESPACE tradeguard_idx;

-- 8. Check: 6 tables, and every constraint ENABLED and VALIDATED
SELECT table_name, status, validated, COUNT(*) AS constraint_count
  FROM user_constraints
 WHERE table_name IN ('PAIR_SPEC', 'TRADER', 'STRATEGY', 'TRADING_ACCOUNT', 'RISK_RULE', 'TRADE')
 GROUP BY table_name, status, validated
 ORDER BY table_name;

-- Evidence: PDB name, user, date and time
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
