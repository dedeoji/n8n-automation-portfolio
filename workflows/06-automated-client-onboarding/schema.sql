-- Supabase (Postgres) tables for the Automated Client Onboarding build.
-- Run in the Supabase SQL Editor. Uses the `leads` table from project 01
-- (the WhatsApp lead setter); if you don't use it, remove the first statement
-- and the "Lead becomes client" node.

-- 1. Let a lead become a client
alter table leads drop constraint if exists leads_status_check;
alter table leads add constraint leads_status_check
  check (status in ('new','qualifying','qualified','nurture','not_now','handoff','booked','client'));

-- 2. Clients
create table clients (
  id bigserial primary key,
  phone text unique not null,
  full_name text,
  first_name text,
  email text,
  stripe_session_id text unique,
  amount_paid_pence int,
  paid_at timestamptz,
  programme_start date,
  programme_end date,
  schedule jsonb,                 -- weekly_checkins, video_calls, changes (bank holiday moves)
  drive_folder_url text,
  airtable_record_id text,
  intake_token text unique,       -- private link for the intake form
  status text not null default 'paid'
    check (status in ('paid','welcome_sent','intake_done','kickoff_booked','ready')),
  agreement_accepted_at timestamptz,
  agreement_signed_name text,
  intake_completed_at timestamptz,
  health_flag boolean,
  kickoff_at timestamptz,
  brief_sent_at timestamptz,
  reminder_sent_at timestamptz,
  created_at timestamptz default now()
);
alter table clients enable row level security;

-- 3. Intake answers (health data stays here, never in Airtable)
create table intake_answers (
  id bigserial primary key,
  client_id bigint references clients(id) on delete cascade,
  answers jsonb,                  -- goals, training set-up, barriers
  health_screening jsonb,         -- 7 answers, notes, consent, flagged questions
  created_at timestamptz default now()
);
alter table intake_answers enable row level security;
