--
-- Full build: schema + seed data + extra ungraded submissions for Query 5.
-- Run against an empty database, from any directory:
--     psql -h localhost -U postgres -d lms_db -v ON_ERROR_STOP=1 -f code/sql/setup.sql
--
\ir create_schema.sql
\ir seed_final.sql
\ir seed_extended.sql
\ir add_ungraded.sql
