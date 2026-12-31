# Case study: Ring customer support operations

**R. Joshuah Roshan** | Data Analyst / Customer Support | simulated portfolio project | Oct - Nov 2026 scenario

## Why I built this report

I currently work in customer support on the Amazon Ring process at Sutherland (Aug 2026 - Present). That gives me a ground-level view of what a support ticket looks like, but I wanted to practise looking at the same work from the team lead's side: *are we hitting SLA, where do tickets escalate, and what does that do to CSAT?*

This is a **support operations** report only. There are no sales, revenue or subscription-value numbers in it, because that is not the work I do or the data I have. It is a simulated ticket dataset that mirrors the kind of extract a support analyst would pull - 60 resolved tickets, 5 October to 4 November 2026, five agents, seven Ring products, ten issue categories and three channels.

## The data I shaped

Three files: `support_tickets.csv` (60 rows), `agents.csv` (5 rows) and `date_dimension.csv` (61 rows, October and November 2026).

- All 60 tickets are `Resolved`, and every ticket has a CSAT score.
- Tickets cover 31 active days from 5 October to 4 November 2026. Every day has at least one ticket, between one and three.
- SLA targets come from the priority: **Critical and High 4 hours, Medium 8 hours, Low 24 hours**. The target is set in M as `SLATargetHours`, and `SLAMetFlag` is `ResolutionHours <= SLATargetHours`.
- One business rule holds for every row: if `Escalated = Yes`, then `FirstContactResolution = No`. Escalated tickets are never first-contact resolutions. The repository test script checks this, and I used it as a data-quality guard while building.

## Decisions I made while building

### 1. Timestamps in, dates for the relationship

`CreatedDate` and `ResolvedDate` are timestamps. Rather than joining a timestamp to a daily calendar, I added `CreatedDateOnly` (`Date.From([CreatedDate])`) in M and used that for the relationship to `DimDate`. The timestamp columns stay on the fact table for any future hour-of-day work; `CreatedHour` is already there, unused on the page for now.

This keeps the daily trend and the date slicer simple, and it avoids the classic mistake of building a date relationship on a column that contains a time of day.

### 2. Boolean flags in M, so the measures stay readable

`CSATFlag` (1 when CSAT is 4 or 5), `EscalatedFlag`, `FCRFlag` and `SLAMetFlag` are all added in Power Query. Each is a 1/0 column. The measures then count flag = 1, and the top-box CSAT measure is just `DIVIDE` of the flag over total tickets.

The one rule I deliberately did **not** add to the model was "escalation means SLA breach". It would have been easy to assume, and wrong: a Low-priority ticket can be escalated at hour 5 and still be inside its 24-hour SLA. In this dataset all 11 escalated tickets did take more than 4 hours, but the report still measures SLA from the priority target, not from escalation. If someone wants to test the overlap they can slice the escalated tickets in the page slicers.

### 3. A small star with two dimensions, and the rest on the fact

The model has `FactTickets` with two dimensions: `DimDate` (on `CreatedDateOnly`) and `DimAgent` (on `AgentID`). Channel, Product, Issue Category, Priority and Status stay on the fact table as degenerate dimensions.

I thought about splitting Product and Issue Category into their own tables. At 60 rows and a one-month window, the extra tables would have added joins and model clutter without changing any measure. With several months and more products, I would split them; for this scope, keeping them on the fact keeps the model easy to read.

`AgentID` and the helper flags are hidden on the fact table. `DimDate` is marked as the date table with `MonthName` and `MonthYear` sorted by hidden numeric keys, the same pattern as my other two reports.

### 4. Three pages, each with a job

- **Support Operations Overview** is the morning huddle: five cards (SLA compliance, total tickets, average resolution, first contact resolution, average CSAT), SLA by priority, daily ticket volume, ticket share by channel and a channel performance table.
- **Issue Drivers & Pareto** is for the team lead who wants to know which categories are breaking SLA. It has escalation and CSAT cards, ticket volume and SLA compliance by issue category, a product support scorecard and the ticket priority mix.
- **Agent & Channel Performance** is for one-to-ones and coaching: agent scorecard, resolved-on-first-contact donut, SLA by agent and FCR by channel.

I called page 2 "Pareto" because the layout sorts categories by volume and shows the SLA gap next to it. It does not draw a cumulative percentage line - with ten categories and 60 tickets I think that line would suggest more precision than the sample supports.

## What the numbers say

- **SLA compliance is 85.0%** (51 of 60) against a 90% target: nine breaches in 31 days. High (75.0%, 5 of 20) and Critical (50.0%, 1 of 2) account for six of the nine; Medium (92.0%) and Low (92.3%) are above target.
- **Average resolution is 6.16 hours** and **FCR is 53.3%** (32 of 60). Average CSAT is **4.23** out of 5, with **80.0%** of surveys scoring 4 or 5.
- **SLA and CSAT move together.** Tickets that met SLA average 4.45 CSAT; tickets that missed average 3.00. That is a 1.45-point gap and the strongest argument I can make for protecting high-priority resolution time.
- **Escalations cost time.** 11 tickets escalated (18.3%). They took 12.91 hours on average against 4.64 for non-escalated tickets, and scored 3.64 CSAT against 4.37.
- **Two issue categories need a playbook.** Device Offline has the weakest SLA (62.5%) with 25.0% FCR and 25.0% escalation. Subscription/Billing takes the longest (8.29h) with 28.6% FCR and 28.6% escalation. Connectivity/Wi-Fi is the highest-volume category (11 tickets) but performs better than both (81.8% SLA, 72.7% FCR).
- **Phone is two-thirds of volume and the weakest channel on first contact.** Phone: 40 tickets (66.7%), 47.5% FCR. Chat: 16 tickets (26.7%), 62.5% FCR and 4.38 CSAT. Email has 100% SLA and 75.0% FCR on only 4 tickets, so I would not build a channel strategy on it yet.
- **People view with care.** Meena K has the highest SLA (92.3%) and fastest resolution (4.60h); Farah S the highest FCR (66.7%) and CSAT (4.47). Vivek T works nights and has the highest Tier 1 escalation rate (23.1%) and lowest CSAT (4.00), which I would treat as a question about night-shift backup before it becomes a performance conversation. Nisha P's three tickets are all Tier 2 escalations routed to her queue; her row is not comparable with Tier 1 agents.

## Things I would fix or add

- **Blank versus zero.** A few table cells render blank instead of 0.0%, because the underlying measure returns blank when a filtered group has no rows on the numerator side (for example, FCR for Nisha P, escalation for two products with no escalations, FCR for Ring Alarm Kit). For a production report I would wrap those measures in `COALESCE ( ..., 0 )` so every cell reads 0.0%. I left the raw behaviour visible here and called it out in the README.
- **Add first response, reopen and backlog fields.** The extract holds resolved tickets only and one row per ticket. I cannot separate first response from follow-up time, see whether a ticket reopened, or show today's open queue.
- **Treat 60 tickets as a prompt, not a verdict.** Per-agent counts are 3 to 16 and per-category counts are 2 to 11. A single CSAT of 2 moves an agent's average noticeably. More months of data would make the agent and category views worth acting on.
- **Consider splitting Product and Issue Category** when the data grows beyond one month.

## Limitations

- Simulated data. No Amazon, Ring or Sutherland records, names or customers are included; agent names are fictional. The report is support operations analytics only and contains no sales KPIs.
- Only resolved tickets are in the extract; there is no open backlog, reopen flag, first-response time or handle time.
- The SQL file in [`sql/support_analysis.sql`](../sql/support_analysis.sql) is a reference layer written for SQL Server and has not been run against a live database.
- The `.pbix` opens with cached data; the `.pbip` reads CSVs through `pDataFolder`, which needs to point at your copy of `data/` before refresh.
