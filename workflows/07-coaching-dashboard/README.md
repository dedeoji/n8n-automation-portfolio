# Coaching Business Dashboard (Looker Studio)

**Demo business:** Second Wind Coaching, a fictional UK online coach for women in perimenopause and menopause.
**Demo video and case study:** [samueloji.netlify.app](https://samueloji.netlify.app)

![Dashboard](dashboard.jpg)

## The problem

Most coaches can't say how many leads they got last week, how many booked a call, or which new clients haven't finished onboarding, without opening WhatsApp, Stripe, their calendar and a spreadsheet and then guessing. So they can't see whether their marketing is working or where people drop off.

## What it does

- One screen with new leads, booked calls, lead-to-client conversion, revenue and hours from payment to ready
- New leads week by week, a funnel from first message to paying client, and clients by onboarding stage
- A "needs attention" list of new clients stuck for 48+ hours
- A date control filters everything, and charts cross-filter when clicked
- Fills itself: the [WhatsApp lead setter](../01-whatsapp-lead-setter) and [client onboarding](../06-automated-client-onboarding) workflows write to the same Supabase database, so a new payment shows up within minutes

## How it works

```mermaid
flowchart LR
    WA[WhatsApp lead setter<br/>project 01] --> DB[(Supabase<br/>leads + clients)]
    ST[Stripe payment +<br/>client onboarding<br/>project 06] --> DB
    DB --> V[SQL views<br/>report_leads, report_clients, report_funnel]
    V -->|read-only user| LS[Looker Studio dashboard]
```

## Files in this folder

| File | What it does |
|------|--------------|
| `sql/01-sample-data.sql` | Optional: 160 sample leads and about 20 sample clients over 12 weeks, in separate `demo_` tables |
| `sql/02-report-views.sql` | The three report views (live + sample data, no personal or health data) |
| `sql/03-readonly-user.sql` | A login for Looker Studio that can only read the views |
| `looker-studio-setup.md` | Connection settings, calculated fields and the page layout |

## Design decisions

- **Views, not tables.** Looker Studio never sees the real tables. The views pick only the columns the coach needs: first names, stages, dates and amounts. Phone numbers, emails and health answers stay in the database (UK GDPR data minimisation).
- **Read-only, least privilege.** The `looker_reader` role can only `select` from the three views, and the views are revoked from Supabase's public API roles.
- **Sample data kept apart.** The `demo_` tables make the dashboard look like a business with 12 weeks of history, without any risk of the live workflows emailing fake clients.
- **Logic in SQL.** Labels, "stuck for 48 hours", hours to ready and the funnel are calculated in the views, so the dashboard stays simple and every chart agrees.

## Stack

Supabase (Postgres) · SQL views · Looker Studio · n8n · Stripe
