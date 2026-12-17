# PL/SQL development (Phases V and VI)

**Student:** MUGISHA Elyse | **ID:** 20251IMA004 | **Group:** I | **Project:** TradeGuard

## Phase V design questions

### 1. Which business problem does each of your procedures and functions solve, and why should that logic live in the database rather than in the application?

**[WRITE YOUR ANSWER]**

### 2. How will your code keep working if the data type or size of a column changes later?

**[WRITE YOUR ANSWER]**

### 3. Which values in your code might change in the future, and how will you avoid writing them directly into the code?

**[WRITE YOUR ANSWER]**

### 4. Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?

**[WRITE YOUR ANSWER]**

### 5. Where should each COMMIT happen: inside the procedure or in the program that calls it? Why?

**[WRITE YOUR ANSWER]**

### 6. What does each window-function result tell you about your business, and what decision could someone make from it?

**[WRITE YOUR ANSWER]**

### 7. How will you prove that every object you created compiled without errors?

**[WRITE YOUR ANSWER]**

### 8. What naming convention will you use for procedures, functions, packages, cursors, exceptions, parameters and variables, and why does a convention matter?

**[WRITE YOUR ANSWER]**

## Phase V objects

Run the scripts in this order, as `elyse_admin` in the PDB (SQL Developer, F5), after `database/ddl/11_trading_tables.sql` and `database/dml/12_trading_data.sql`.

| Order | Object | Type | Task |
|---|---|---|---|
| 1 | `fn_get_account_id` | Lookup function | Finds the account number of a code such as ACC-01 |
| 2 | `fn_calc_pips` | Calculation function | Result of a price move in pips |
| 3 | `fn_calc_position_size` | Calculation function | Largest trade size that respects the risk limit |
| 4 | `fn_is_market_open` | Validation function | Y if a real price bar exists for that hour, otherwise N |
| 5 | `fn_get_win_rate` | Calculation function | Percentage of closed trades that made a profit |
| 6 | `risk_pkg` | Package | All the risk rules. `get_start_balance` and `assert_account_active` are private |
| 7 | `pr_open_trade` | Procedure (IN, IN OUT, OUT) | Opens a trade at the real price if every rule is respected |
| 8 | `pr_close_trade` | Procedure (IN, OUT) | Closes a trade and updates the balance as one unit |
| 9 | `pr_monthly_report` | Procedure (IN, OUT) | Report of one account and month, with an explicit cursor |
| 10 | `pr_suspend_risky_accounts` | Procedure (IN, OUT) | Suspends accounts that reached their daily loss limit, with BULK COLLECT and FORALL |

The five queries in `analytics/` use RANK, LAG, running SUM and MAX, RATIO_TO_REPORT and ROW_NUMBER. Each file starts with its business question.

## Error messages

| Code | Meaning |
|---|---|
| ORA-20001 | The pair has no row in PAIR_SPEC |
| ORA-20002 | The side is not BUY or SELL |
| ORA-20003 | A required value is missing |
| ORA-20004 | The account does not exist |
| ORA-20005 | The stop-loss is equal to the entry price |
| ORA-20006, ORA-20007 | The pair or the strategy does not exist |
| ORA-20010 | The account is not active |
| ORA-20011, ORA-20015 | The stop-loss is missing, or on the wrong side |
| ORA-20012 | The market was closed |
| ORA-20013 | The daily loss limit is reached |
| ORA-20014, ORA-20016 | The trade is too large, or smaller than 0.01 lot |
| ORA-20017 | The take-profit is on the wrong side |
| ORA-20020 to ORA-20023 | The trade does not exist, is already closed, would close before it opened, or the exit price never existed |
| ORA-20024 | The loss is larger than the balance |
| ORA-20030 | Change refused: today is a weekday or a public holiday |
| ORA-20031 | Only the owner may set a test date |
| ORA-20040 | The sort order of `pr_list_trades` is not allowed |

## Phase V test results (16 December 2026)

Each script prints the expected and the actual result of every test, and undoes its changes.

| Script | Tests | Passed | Failed | Evidence |
|---|---|---|---|---|
| [01_test_functions.sql](../tests/01_test_functions.sql) | 28 | 28 | 0 | `phase5_test_functions_1.png`, `_2.png` |
| [02_test_open_close.sql](../tests/02_test_open_close.sql) | 31 | 31 | 0 | `phase5_test_open_close_1.png`, `_2.png` |
| [03_test_report_suspend.sql](../tests/03_test_report_suspend.sql) | 13 | 13 | 0 | `phase5_test_report_suspend_1.png`, `_2.png` |

**Rollback proof:** part D of `02_test_open_close.sql` makes the second update of `pr_close_trade` fail. The trade is still OPEN afterwards, so the first update was undone too.

## Phase VI: triggers and auditing

Run these after Phase V, as `elyse_admin` (SQL Developer, F5).

| Order | Script | What it creates |
|---|---|---|
| 1 | [13_audit_tables.sql](../database/ddl/13_audit_tables.sql) | HOLIDAYS and AUDIT_LOG |
| 2 | [01_fn_get_block_reason.sql](triggers/01_fn_get_block_reason.sql) | Is this day blocked, and why? |
| 3 | [02_fn_get_upcoming_holidays.sql](triggers/02_fn_get_upcoming_holidays.sql) | Holidays of the upcoming month |
| 4 | [03_audit_pkg_spec.sql](triggers/03_audit_pkg_spec.sql), [04_audit_pkg_body.sql](triggers/04_audit_pkg_body.sql) | Day check and audit log, saved with an autonomous transaction |
| 5 | [01_pr_open_trade.sql](procedures/01_pr_open_trade.sql) | Run again: it now logs refused trades and needs `audit_pkg` |
| 6 | [05_trg_day_rules.sql](triggers/05_trg_day_rules.sql) | Five simple triggers |
| 7 | [06_trg_trade_rules.sql](triggers/06_trg_trade_rules.sql) | Compound trigger on TRADE |
| 8 | [05_pr_list_trades.sql](procedures/05_pr_list_trades.sql) | Sorted list of trades, safe against SQL injection |
| 9 | [14_roles_and_users.sql](../database/ddl/14_roles_and_users.sql) | Roles and users (asks for two passwords) |

**Test date:** `audit_pkg.set_test_date` lets the owner test a weekend on a weekday. It works only in that session, and each use is logged.

## Phase VI test results (17 December 2026)

| Script | Tests | Passed | Failed | Evidence |
|---|---|---|---|---|
| [04_test_calendar.sql](../tests/04_test_calendar.sql) | 15 | 15 | 0 | `phase6_02_test_calendar.png` |
| [05_test_triggers.sql](../tests/05_test_triggers.sql) | 29 | 29 | 0 | `phase6_05_test_triggers_1.png` to `_3.png` |
| [06_test_access.sql](../tests/06_test_access.sql), employee | 12 | 12 | 0 | `phase6_07_access_employee.png` |
| [06_test_access.sql](../tests/06_test_access.sql), auditor | 12 | 12 | 0 | `phase6_07_access_auditor.png` |
| [07_test_sql_injection.sql](../tests/07_test_sql_injection.sql) | 11 | 11 | 0 | `phase6_08_sql_injection.png` |

Tests 02 and 03 of Phase V were run again with the triggers on: 31 and 13 passed, 0 failed.
