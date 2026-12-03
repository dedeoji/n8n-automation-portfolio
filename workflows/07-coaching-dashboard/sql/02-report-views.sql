-- Report views for Looker Studio.
-- They combine live data (from projects 01 and 06) with the optional sample data,
-- and leave out phone numbers, emails and health answers.
-- If you don't load the sample data, delete the "union all ... demo_" parts.

create or replace view report_leads as
select source, created_at, stage_label, score, status_label, booked_at, became_client,
       score >= 7 as qualified, booked_at is not null as booked_call
from (
  select 'Live' as source, created_at, stage, score, status, booked_at, status = 'client' as became_client
  from leads where not opted_out
  union all
  select 'Sample', created_at, stage, score, status, booked_at, status = 'client'
  from demo_leads
) l
cross join lateral (select
  case stage when 'peri' then 'Perimenopause' when 'post' then 'Postmenopause'
             when 'not_sure' then 'Not sure' when 'neither' then 'Neither' else 'Unknown' end as stage_label,
  case status when 'client' then 'Client' when 'booked' then 'Call booked' when 'qualified' then 'Qualified'
              when 'nurture' then 'Nurture' when 'not_now' then 'Not now' when 'handoff' then 'Handed to coach'
              else 'Qualifying' end as status_label) x;

create or replace view report_clients as
select source, first_name, paid_at, amount_gbp, status_label, health_flag,
       intake_completed_at, kickoff_at, brief_sent_at, reminder_sent_at is not null as reminder_sent,
       round(extract(epoch from brief_sent_at - paid_at) / 3600.0, 1) as hours_to_ready,
       (status in ('welcome_sent', 'intake_done')
         and coalesce(intake_completed_at, paid_at) < now() - interval '48 hours') as stuck
from (
  select 'Live' as source, first_name, paid_at, amount_paid_pence / 100.0 as amount_gbp, status,
         health_flag, intake_completed_at, kickoff_at, brief_sent_at, reminder_sent_at
  from clients
  union all
  select 'Sample', first_name, paid_at, 1497.0, status,
         health_flag, intake_completed_at, kickoff_at, brief_sent_at, reminder_sent_at
  from demo_clients
) c
cross join lateral (select
  case status when 'paid' then '1. Paid' when 'welcome_sent' then '2. Welcome sent'
              when 'intake_done' then '3. Intake done' when 'kickoff_booked' then '4. Kickoff booked'
              when 'ready' then '5. Ready' end as status_label) x;

create or replace view report_funnel as
select 1 as step_order, '1. Leads' as step, count(*) as people from report_leads
union all select 2, '2. Qualified (7+)', count(*) from report_leads where qualified
union all select 3, '3. Booked a call', count(*) from report_leads where booked_call
union all select 4, '4. Became a client', count(*) from report_leads where became_client;

-- Keep the views off Supabase's public API
revoke all on report_leads, report_clients, report_funnel from anon, authenticated;
