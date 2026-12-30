-- Runs once, when the volume is empty. Read-only login that Metabase uses.
create role metabase_reader login password '123456';
create schema if not exists dwh;
grant usage on schema dwh to metabase_reader;
grant select on all tables in schema dwh to metabase_reader;
-- dbt drops and recreates the tables on every run; this covers the new ones.
alter default privileges in schema dwh grant select on tables to metabase_reader;
