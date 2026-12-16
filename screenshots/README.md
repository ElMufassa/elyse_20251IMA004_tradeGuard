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
