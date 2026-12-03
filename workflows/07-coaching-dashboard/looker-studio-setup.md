# Looker Studio setup

## 1. Connect to Supabase

Use the **Session pooler** connection from Supabase (**Connect → Session pooler**). Looker Studio can't reach the direct connection on the free plan.

| Field | Value |
|------|------|
| Host | `aws-0-<region>.pooler.supabase.com` (from the Connect screen) |
| Port | `5432` |
| Database | `postgres` |
| Username | `looker_reader.<your project ref>` (the pooler needs the project ref after the dot) |
| Password | the `looker_reader` password |
| SSL | off on the Basic tab, or use the JDBC URL tab with `?sslmode=require` |

If Looker Studio says "access denied", test the same login in another client (for example an n8n Postgres credential with "Ignore SSL issues" on). That tells you whether the problem is the password or Looker Studio.

Create three data sources (`report_leads`, `report_clients`, `report_funnel`) and set data freshness to 15 minutes.

## 2. Calculated fields

**Leads** data source:

| Field | Formula |
|------|------|
| Booked calls | `SUM(CASE WHEN booked_call THEN 1 ELSE 0 END)` |
| Clients won | `SUM(CASE WHEN became_client THEN 1 ELSE 0 END)` |
| Lead to client % | `SUM(CASE WHEN became_client THEN 1 ELSE 0 END) / COUNT(created_at)` (type: Percent) |

**Clients** data source:

| Field | Formula |
|------|------|
| Revenue | `SUM(amount_gbp)` (type: Currency GBP) |
| Stuck clients | `SUM(CASE WHEN stuck THEN 1 ELSE 0 END)` |
| Health flags | `SUM(CASE WHEN health_flag THEN 1 ELSE 0 END)` |

## 3. Page layout (1600 × 900, dark theme)

- **Header:** title, subtitle ("includes sample data") and a date range control (Advanced: today minus 90 days to today)
- **Six scorecards:** New leads (Record Count), Booked calls, Lead to client %, Revenue, Hours to onboard (Average of `hours_to_ready`), Stuck clients (in red). Client cards use `paid_at` as their date range dimension.
- **New leads per week:** time series, `created_at` as ISO Year Week
- **From lead to client:** horizontal bar chart from `report_funnel`, sorted by `step`
- **Clients by onboarding stage:** column chart of `status_label`
- **Needs attention:** table of `first_name`, `status_label`, `paid_at`, `reminder_sent`, filtered to `stuck = true`

Leave every chart's default date range on **Auto**, so the date control filters all of them. Clicking a point in a chart cross-filters the others; **Reset** clears it.
