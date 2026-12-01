-- Optional: sample data so the dashboard has 12 weeks of history.
-- It lives in separate tables (demo_leads, demo_clients). The n8n workflows never
-- read these tables, so the reminder job can't email sample clients.

select setseed(0.42);

create table demo_leads as
with base as (
  select g as id,
         now() - (power(random(), 1.4) * 84 || ' days')::interval as created_at,
         random() as r1, random() as r2, random() as r3, random() as r4
  from generate_series(1, 160) g
)
select id,
  (array['Sarah','Emma','Claire','Louise','Rachel','Joanne','Nicola','Helen','Kate','Lisa',
         'Amanda','Victoria','Gemma','Lucy','Michelle','Karen','Alison','Fiona','Debbie','Jane'])
    [1 + floor(r3 * 20)::int] as first_name,
  case when r1 < 0.45 then 'peri' when r1 < 0.80 then 'post'
       when r1 < 0.95 then 'not_sure' else 'neither' end as stage,
  least(10, greatest(0, round(r2 * 10 + case when r1 < 0.80 then 1 else -3 end)))::int as score,
  r4, created_at
from base;

alter table demo_leads add column status text, add column booked_at timestamptz;

update demo_leads set status = case
  when score >= 8 and r4 < 0.70 then 'booked'
  when score >= 7 then 'qualified'
  when score >= 5 then 'nurture'
  when score >= 3 then 'not_now'
  when r4 < 0.08 then 'handoff'
  else 'qualifying' end;

update demo_leads set status = 'client' where status = 'booked' and random() < 0.55;
update demo_leads set booked_at = created_at + ((1 + random() * 2) || ' days')::interval
where status in ('booked', 'client');

create table demo_clients as
select id, first_name,
       booked_at + ((1 + random() * 4) || ' days')::interval as paid_at,
       random() as r
from demo_leads where status = 'client';

alter table demo_clients
  add column status text, add column health_flag boolean,
  add column intake_completed_at timestamptz, add column kickoff_at timestamptz,
  add column brief_sent_at timestamptz, add column reminder_sent_at timestamptz;

update demo_clients set paid_at = least(paid_at, now() - interval '2 hours');

update demo_clients set
  status = case
    when r < 0.12 and paid_at < now() - interval '3 days' then 'welcome_sent'     -- stuck
    when paid_at > now() - interval '36 hours' then 'welcome_sent'
    when paid_at > now() - interval '3 days'  then 'intake_done'
    else 'ready' end;

update demo_clients set
  reminder_sent_at = case when status = 'welcome_sent' and paid_at < now() - interval '48 hours'
                          then paid_at + interval '48 hours' end,
  intake_completed_at = case when status <> 'welcome_sent'
                          then paid_at + ((0.2 + random() * 1.3) || ' days')::interval end;

update demo_clients set
  health_flag   = case when intake_completed_at is not null then random() < 0.3 end,
  kickoff_at    = case when status = 'ready' then intake_completed_at + ((2 + random() * 4) || ' days')::interval end,
  brief_sent_at = case when status = 'ready' then intake_completed_at + ((1 + random() * 20) || ' hours')::interval end;

-- A different first name for every sample client
with n as (select id, row_number() over (order by id) as rn from demo_clients)
update demo_clients d
set first_name = (array['Sarah','Emma','Louise','Rachel','Joanne','Nicola','Helen','Kate','Lisa',
  'Amanda','Victoria','Gemma','Lucy','Michelle','Karen','Alison','Fiona','Debbie','Jane','Tracey',
  'Paula','Sam','Becky','Hannah'])[n.rn]
from n where d.id = n.id;

-- The 4 most recent clients are still waiting to book their kickoff call
with r as (select id, row_number() over (order by paid_at desc) as rn from demo_clients where status = 'ready')
update demo_clients d
set status = 'intake_done',
    intake_completed_at = now() - ((6 + random() * 30) || ' hours')::interval,
    kickoff_at = null, brief_sent_at = null
from r where d.id = r.id and r.rn <= 4;

alter table demo_leads enable row level security;
alter table demo_clients enable row level security;
revoke all on demo_leads, demo_clients from anon, authenticated;
