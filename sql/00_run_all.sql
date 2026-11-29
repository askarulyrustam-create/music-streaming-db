-- Runs the whole project in the right order.
-- Usage (from the repository folder):
--   psql -U postgres -d music_streaming -f sql/00_run_all.sql
\set ON_ERROR_STOP on
\ir 01_schema.sql
\ir 02_data.sql
\ir 03_dml.sql
\ir 04_queries.sql
