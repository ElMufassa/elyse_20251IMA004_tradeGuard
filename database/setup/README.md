# database/setup

Phase III scripts, run in order in SQL Developer (open the file, choose the connection, press F5).
PDB name: `gi_20251ima004_elyse_trade_db` (Oracle AI Database 26ai Free).

| Order | Script | Run as | Task |
|---|---|---|---|
| 1 | `01_create_pdb.sql` | SYS (SYSDBA), root container | Create the PDB, open it, save its state |
| 2 | `02_create_user.sql` | SYS (SYSDBA), root container | Create `elyse_admin` with the DBA role |
| 3 | `03_tablespaces.sql` | SYS (SYSDBA), root container | Create the three tablespaces, set the user defaults and quotas |
| 4 | `04_archive_log.sql` | SYS (SYSDBA), root container | Show the archive log mode and explain why it is a CDB setting |
| 5 | `05_verify.sql` | `elyse_admin`, inside the PDB | Verification queries |
| 6 | `06_em_express.sql` | SYS (SYSDBA), root container | Set the EM Express HTTPS port (5504) |

Notes:
- EM Express is not available on this Oracle version (port 5504 answers "Not Implemented" at `/em`), so SQL Developer's DBA panel was used for the tablespaces screenshot.
- Archive logging is a CDB setting. The commands to enable it on a local installation are in `04_archive_log.sql`, commented out so the script is safe on the shared lab server.
