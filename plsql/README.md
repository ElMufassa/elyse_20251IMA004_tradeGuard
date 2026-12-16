# Phase V: PL/SQL development

**Student:** MUGISHA Elyse | **ID:** 20251IMA004 | **Group:** I | **Project:** TradeGuard

## Design questions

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

## What is in this folder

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

## Recorded test results (16 December 2026)

Each script prints the expected and the actual result of every test, and undoes its changes.

| Script | Tests | Passed | Failed | Evidence |
|---|---|---|---|---|
| [01_test_functions.sql](../tests/01_test_functions.sql) | 28 | 28 | 0 | `phase5_test_functions_1.png`, `_2.png` |
| [02_test_open_close.sql](../tests/02_test_open_close.sql) | 31 | 31 | 0 | `phase5_test_open_close_1.png`, `_2.png` |
| [03_test_report_suspend.sql](../tests/03_test_report_suspend.sql) | 13 | 13 | 0 | `phase5_test_report_suspend_1.png`, `_2.png` |

**Rollback proof:** part D of `02_test_open_close.sql` makes the second update of `pr_close_trade` fail. The trade is still OPEN afterwards, so the first update was undone too.
