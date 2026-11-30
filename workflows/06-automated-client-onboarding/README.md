# Automated Client Onboarding (UK coaches)

**Demo business:** Second Wind Coaching, a fictional UK online strength coach for women in perimenopause and menopause, selling a 16-week programme for £1,497.
**Demo video and case study:** [samueloji.netlify.app](https://samueloji.netlify.app)

## The problem

For most coaches, the first week with every new client goes on admin: the welcome email, chasing the intake form and health questions, getting the agreement signed, sending the booking link, and copying it all into a spreadsheet. It's slow, steps get missed, and in a health niche a missed health answer is a real risk.

## What it does

- Starts the moment a Stripe payment completes
- Plans the 16-week programme in Python: start date on the first working Monday with at least 7 days' notice, weekly Friday check-ins and 4 video calls, moved around England & Wales bank holidays
- Saves the client in Supabase, turns her WhatsApp lead into a client, and creates her record plus all 20 sessions in the coach's Airtable dashboard
- Sends a personal welcome email within a minute, with her dates, any bank holiday changes and a private link to her intake form
- One-page intake form: goals, training set-up, a 7-question health check with consent, and the signed coaching agreement
- Any "yes" on the health check flags her in Airtable and emails the coach before any plan is written. The AI never gives medical advice
- When she books her kickoff call on Cal.com, her status updates and OpenAI writes the coach a one-page brief with her goals, what stopped her before and three questions to ask
- Every hour: one gentle reminder to anyone stuck for 48 hours (form not filled in, or call not booked), in UK daytime only, never twice

## How it works

```mermaid
flowchart LR
    ST[Stripe checkout] --> PP[Plan programme<br/>Python, bank holidays]
    PP --> SC[(Supabase<br/>clients)]
    SC --> AT[Airtable<br/>client + 20 sessions]
    AT --> WE[Welcome email<br/>Gmail]
    WE --> FORM[Intake form<br/>n8n Form, private token]
    FORM --> IA[(Supabase<br/>intake_answers)]
    IA --> HF{Health flag?}
    HF -->|yes| ALERT[Alert the coach]
    HF --> KL[Kickoff link email]
    ALERT --> KL
    KL --> CAL[Cal.com booking<br/>webhook]
    CAL --> BRIEF[AI brief<br/>OpenAI] --> COACH[Email + Airtable: Ready]
    CRON[Every hour] --> REM[One reminder after 48 h]
```

## Workflows in this folder

| File | What it does |
|------|--------------|
| `new-client-onboarding.json` | Stripe Trigger → Plan programme (Python) → Save client → Lead becomes client → Airtable client + sessions → Welcome email → status `welcome_sent` |
| `intake-form.json` | One-page n8n form → checks the private token → saves answers and the signed agreement → Airtable status and health flag → health alert to the coach → kickoff booking email |
| `kickoff-booked.json` | Cal.com webhook → status `kickoff_booked` → gathers client, intake and WhatsApp answers → OpenAI writes the brief → emails the coach → Airtable: Ready with the brief |
| `onboarding-reminders.json` | Every hour: one reminder to clients stuck for 48 hours, only between 9am and 7pm UK time |
| `schema.sql` | The Supabase tables (`clients`, `intake_answers`) |
| `n8n-task-runners.json` | Config for n8n's external Python task runner (standard library allowed) |

## Setup

1. Run `schema.sql` in Supabase.
2. In Airtable, create a base with two tables:
   - **Clients:** Name, Status (single select: Paid, Welcome sent, Intake done, Kickoff booked, Ready), Email, Phone, Programme start, Programme end, Paid (currency), Health flag (checkbox), Kickoff call (date and time), Client brief (long text), Supabase ID (number)
   - **Sessions:** Session, Client (link to Clients), Date, Type (single select: Check-in, Video call), Note, Done (checkbox)
3. Import the four workflows and connect your credentials (Stripe, Postgres, Airtable, Gmail, OpenAI).
4. Replace the placeholders: `YOUR_AIRTABLE_BASE_ID`, `YOUR_CLIENTS_TABLE_ID`, `YOUR_SESSIONS_TABLE_ID`, `YOUR_CAL_USERNAME`, `your-n8n-domain.example.com` and `you@example.com` (the coach's inbox).
5. Create a Stripe payment link that collects name and phone, and add `?client_reference_id=<phone>` if you match leads by phone.
6. In Cal.com, add a webhook for **Booking created** on the kickoff event, pointing at `/webhook/second-wind-kickoff`.
7. Python in n8n needs the external task runner (`n8nio/runners`) with `n8n-task-runners.json` mounted at `/etc/n8n-task-runners.json`.

## Design decisions

- **Health data stays in Supabase.** Airtable only gets a yes/no health flag, never the answers (UK GDPR data minimisation). Health answers need explicit consent on the form.
- **The AI never decides anything health-related.** Health flags come from fixed code; the brief is told never to give medical advice and to say "discuss on the call and consider GP clearance".
- **Every step is safe to run twice.** The client insert only overwrites on a new Stripe session, Airtable update nodes only send the fields they change, and the reminder sets `reminder_sent_at` in the same query that picks the client, so nobody gets two.
- **Private links, not logins.** Each client gets a random token; the form only accepts it once.
- **Bank holidays are data.** The England & Wales dates live in one dictionary in the Python node; update it once a year.

## Stack

n8n (self-hosted in Docker) · Stripe · Python · Supabase (Postgres) · Airtable · n8n Forms · Cal.com · OpenAI (gpt-4o-mini) · Gmail API · JavaScript · SQL
