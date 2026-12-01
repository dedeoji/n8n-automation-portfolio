-- A read-only login for Looker Studio that can only see the three report views.
-- Use a long password made of letters and numbers only: characters like @ : / # %
-- can break the connection string.

create role looker_reader with login password 'CHOOSE_A_LONG_PASSWORD';
grant usage on schema public to looker_reader;
grant select on report_leads, report_clients, report_funnel to looker_reader;

-- Later, to change the password:
-- alter role looker_reader with password 'NEW_PASSWORD';
