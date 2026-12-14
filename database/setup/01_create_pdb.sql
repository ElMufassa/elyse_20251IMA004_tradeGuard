SET LINESIZE 200
COLUMN name FORMAT A32
COLUMN con_name FORMAT A32
COLUMN open_mode FORMAT A12
SELECT name, open_mode FROM v$pdbs;
SELECT con_name, state FROM dba_pdb_saved_states;
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS date_time FROM dual;