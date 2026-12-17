# screenshots

Evidence for Phase III. Each screenshot shows the PDB name `GI_20251IMA004_ELYSE_TRADE_DB` and the date and time.

| File | What it shows |
|---|---|
| 01_show_pdbs.png | The PDB is `READ WRITE` and its saved state is `OPEN` (run from the root container) |
| 02_connected_as_admin.png | Connected as `ELYSE_ADMIN` inside the PDB |
| 03_verify_output.png | Output of `05_verify.sql`: PDB open, user defaults and quotas, tablespace sizes, archive log mode |
| 04_archive_log_mode.png | Archive log mode of the database from the root container (`NOARCHIVELOG`) and the explanation |
| 05_dba_panel_tablespaces.png | SQL Developer DBA panel: the PDB connection and the three tablespaces |
| 05_em_express_port_5504.png | EM Express port set to 5504; `/em` is not implemented on this Oracle version |

## Phase IV

Tests run on 16 December 2026 print the PDB name, user and time in the output. Earlier pictures show the connection `Elyse_PDB`, which is the SQL Developer connection to the same PDB.

| File | What it shows |
|---|---|
| phase4_01_tables.png | 01: six tables created in TRADEGUARD_DATA |
| phase4_02_constraints.png | 02: 53 constraints, ENABLED and VALIDATED |
| phase4_03_indexes.png | 03: indexes in TRADEGUARD_IDX |
| phase4_04_views_1.png | 04: header and reporting view |
| phase4_04_views_2.png | 04: reporting view result and summary view |
| phase4_04_views_3.png | 04: summary result and read-only view |
| phase4_04_views_4.png | 04: ORA-42399 and the list of views |
| phase4_05_staging_tables.png | 05: staging tables created |
| phase4_05_staging_hour_loaded.png | 05: 93,084 hourly rows imported |
| phase4_05_staging_news_loaded.png | 05: 1,133 news rows imported |
| phase4_06_clean.png | 06: rows changed by each cleaning step |
| phase4_07_load_counts.png | 07: row counts after loading |
| phase4_08_constraint_tests_1.png | 08: PRIMARY KEY and UNIQUE |
| phase4_08_constraint_tests_2.png | 08: composite UNIQUE and FOREIGN KEY |
| phase4_08_constraint_tests_3.png | 08: NOT NULL and CHECK |
| phase4_08_constraint_tests_4.png | 08: CHECK tests 5b to 5d |
| phase4_08_constraint_tests_5.png | 08: DEFAULT, IDENTITY and ROLLBACK |
| phase4_09_cascade_tests_1.png | 09: ON DELETE CASCADE, 2 to 0 to 2 |
| phase4_09_cascade_tests_2.png | 09: ON DELETE SET NULL, 146 to 156 |
| phase4_09_cascade_tests_3.png | 09: NO ACTION, deletes rejected |
| phase4_09_cascade_tests_4.png | 09: NO ACTION and key updates |
| phase4_10_validation_1.png | 10: row counts, difference 0 |
| phase4_10_validation_2.png | 10: orphans 0, constraint status |
| phase4_10_validation_3.png | 10: business rules 0, join |
| phase4_10_validation_4.png | 10: GROUP BY and subquery |
| phase4_test_queries_1.png | Joins |
| phase4_test_queries_2.png | GROUP BY |
| phase4_test_queries_3.png | Subqueries |
| phase4_test_queries_4.png | The three views |
| phase4_index_plan_before.png | Plan before the index: full scan, cost 109 |
| phase4_index_plan_after.png | Plan after the index: range scan, cost 2 |

## Phase V

| File | What it shows |
|---|---|
| phase5_trading_tables.png | 11: 6 trading tables, 57 constraints ENABLED and VALIDATED |
| phase5_trading_data_1.png | 12: 403 trades created, result per account |
| phase5_trading_data_2.png | 12: four checks, all 0 |
| phase5_risk_pkg_compiled.png | RISK_PKG: specification and body VALID |
| phase5_test_functions_1.png | Functions: 28 tests passed |
| phase5_test_functions_2.png | Functions: all VALID, PDB name |
| phase5_test_open_close_1.png | Open and close: 31 tests passed, rollback proof |
| phase5_test_open_close_2.png | Open and close: example message, objects VALID, PDB name |
| phase5_test_report_suspend_1.png | Report and suspension: 13 tests passed |
| phase5_test_report_suspend_2.png | Report and suspension: all 11 objects VALID, PDB name |
| phase5_analytics_1_account_ranking.png | RANK |
| phase5_analytics_2_monthly_change.png | LAG |
| phase5_analytics_3_max_drawdown.png | Running SUM and MAX |
| phase5_analytics_4_strategy_comparison.png | RANK and RATIO_TO_REPORT |
| phase5_analytics_5_losing_streak.png | ROW_NUMBER |

## Phase VI

Run on 17 December 2026.

| File | What it shows |
|---|---|
| phase6_01_audit_tables_1.png | 13: HOLIDAYS and AUDIT_LOG created |
| phase6_01_audit_tables_2.png | 13: holidays inserted |
| phase6_01_audit_tables_3.png | 13: the 15 holidays with their day of the week |
| phase6_01_audit_tables_4.png | 13: 14 constraints ENABLED and VALIDATED, PDB name |
| phase6_02_test_calendar.png | Calendar functions: 15 tests passed |
| phase6_03_day_triggers_1.png | Simple triggers compiled |
| phase6_03_day_triggers_2.png | Five simple triggers ENABLED |
| phase6_04_compound_trigger_1.png | Compound trigger, first part |
| phase6_04_compound_trigger_2.png | Compound trigger, last part, ENABLED |
| phase6_05_test_triggers_1.png | 29 tests passed, and the message a user sees |
| phase6_05_test_triggers_2.png | Six triggers ENABLED, and the audit log |
| phase6_05_test_triggers_3.png | Audit log with allowed and denied attempts, PDB name |
| phase6_06_roles_and_users_1.png | 14: profile and roles created |
| phase6_06_roles_and_users_2.png | 14: users created |
| phase6_06_roles_and_users_3.png | 14: the 17 rights of the two roles |
| phase6_07_access_employee.png | Access test as TG_EMPLOYEE: 12 tests passed |
| phase6_07_access_auditor.png | Access test as TG_AUDITOR: 12 tests passed |
| phase6_08_sql_injection.png | SQL injection: 11 tests passed |
| phase6_09_audit_queries_1.png | Audit queries 1 and 2: attempts per user and per table |
| phase6_09_audit_queries_2.png | Audit query 3: which rule refuses the most |
| phase6_09_audit_queries_3.png | Audit queries 4 and 5: last refusals, use of test dates |
| phase6_10_phase5_open_close_1.png | Phase V test 02 with the triggers on: 31 passed |
| phase6_10_phase5_open_close_2.png | Test 02: objects VALID, PDB name |
| phase6_10_phase5_report_suspend_1.png | Phase V test 03 with the triggers on: 13 passed |
| phase6_10_phase5_report_suspend_2.png | Test 03: 16 objects VALID, PDB name |
| phase6_11_trace_1.png | The two traced transactions |
| phase6_11_trace_2.png | TKPROF commands, PDB name |
| phase6_12_tkprof.png | TKPROF run for both trace files |
