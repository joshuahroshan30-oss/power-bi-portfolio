# Amazon Ring Customer Support Operations Analytics

**Power BI portfolio project - customer support SLA, quality and agent performance**

This is a **support operations** report, not a sales or revenue dashboard. It covers **60 resolved support tickets** handled between **5 Oct and 4 Nov 2026** by a five-person team supporting Ring video doorbells, cameras, an alarm kit and Protect Plan subscribers. I built it to answer the questions a support team lead asks every morning: *are we meeting SLA, where are tickets escalating, and is CSAT holding up?*

> **Data note:** this is a simulated ticket dataset modelled on the Ring support process I work on as **Customer Support (Amazon Ring process) at Sutherland Global Services (Aug 2026 - Present)**. It is not a real Amazon or Sutherland extract, and no customer, agent or employer data is included. Every number in this README comes from the CSV files in [`data/`](./data) and is reproduced by [`tools/Measure-KPIs.ps1`](../tools/Measure-KPIs.ps1).

---

## Dashboard pages

| Support Operations Overview | Issue Drivers & Pareto |
|---|---|
| ![Support Operations Overview](./documentation/dashboard-preview.png) | ![Issue Drivers and Pareto](./documentation/issue-drivers.png) |

![Agent and Channel Performance](./documentation/agent-performance.png)

All three screenshots are from the saved `RingSupportAnalytics.pbix` open in Power BI Desktop.

---

## At a glance

| | |
|---|---|
| **Role / context** | Customer Support (Amazon Ring process), Sutherland Global Services - Aug 2026 to Present |
| **Report period** | 5 Oct 2026 - 4 Nov 2026 (31 days, every day has at least one ticket) |
| **Grain** | One row per support ticket in `FactTickets` |
| **Data size** | 60 tickets, 5 agents, 61 calendar dates, 10 issue categories, 7 products, 3 channels |
| **Tools** | Power BI Desktop, Power Query (M), DAX, star schema modelling, SQL (validation scripts), CSV exports |
| **Main file** | [`RingSupportAnalytics.pbix`](./RingSupportAnalytics.pbix) (opens with cached data) |
| **Source project** | [`RingSupportAnalytics.pbip`](./RingSupportAnalytics.pbip) (PBIR report + TMDL semantic model) |

### Headline results

| KPI | Result | Definition |
|---|---:|---|
| Total tickets | **60** | All tickets, all resolved |
| SLA met / breached | **51 / 9** | `ResolutionHours <= SLATargetHours` |
| SLA compliance | **85.0%** | 51 of 60, against a 90.0% target |
| Average resolution time | **6.16 hours** | Mean `ResolutionHours` |
| First contact resolution (FCR) | **53.3%** | 32 of 60 tickets resolved on first contact |
| Escalated tickets | **11 (18.3%)** | Tickets with `Escalated = Yes` |
| Average CSAT | **4.23 / 5** | Mean of 1-5 CSAT score |
| CSAT top box (4 or 5) | **80.0%** | 48 of 60 surveys scored 4 or 5 |
| Avg CSAT when SLA met vs missed | **4.45 vs 3.00** | 1.45-point gap |
| Tickets per active day | **1.94** | 60 tickets / 31 active days |

### SLA targets used in the data

| Priority | Target | Tickets | SLA met |
|---|---:|---:|---:|
| Critical | 4 hours | 2 | 50.0% |
| High | 4 hours | 20 | 75.0% |
| Medium | 8 hours | 25 | 92.0% |
| Low | 24 hours | 13 | 92.3% |
| **Total** | | **60** | **85.0%** |

The target is set in Power Query (`SLATargetHours`) and `SLAMetFlag` is `ResolutionHours <= SLATargetHours`. Escalated is tracked separately and does not automatically mean breached: all 11 escalated tickets took more than 4 hours to resolve, but a Low (24-hour) or Medium (8-hour) ticket can be escalated and still meet its priority SLA.

---

## What the data shows

### 1. SLA is 5 points below target, and most misses are on high-priority tickets

- 51 of 60 tickets met SLA (85.0%) against the 90.0% target - **9 breaches** in 31 days.
- 6 of the 9 breaches are High or Critical: **5 of 20 High** tickets (75.0% SLA) and **1 of 2 Critical** tickets (50.0%). Medium (92.0%) and Low (92.3%) are above target.
- Average resolution time follows priority as intended: Critical 3.28h, High 3.99h, Medium 5.49h, Low 11.23h. High tickets sit right on the 4-hour line on average, so a small delay pushes a batch over.
- CSAT shows the cost of a miss: **4.45 when SLA is met, 3.00 when missed**, and **80.0% of surveys are 4 or 5**. Overall CSAT is 4.23.

### 2. Four issue categories drive half the volume

| Issue category | Tickets | Share | SLA % | FCR % | Escalation % | Avg resolution (h) | Avg CSAT |
|---|---:|---:|---:|---:|---:|---:|---:|
| Connectivity/Wi-Fi | 11 | 18.3% | 81.8% | 72.7% | 9.1% | 7.32 | 4.27 |
| Setup & Installation | 10 | 16.7% | 90.0% | 60.0% | 20.0% | 4.87 | 4.40 |
| Device Offline | 8 | 13.3% | **62.5%** | **25.0%** | 25.0% | 6.90 | 4.12 |
| Subscription/Billing | 7 | 11.7% | 85.7% | **28.6%** | **28.6%** | 8.29 | 4.14 |
| Motion Alerts | 6 | 10.0% | 100.0% | 83.3% | 16.7% | 5.03 | 4.50 |
| Video Quality | 5 | 8.3% | 100.0% | 40.0% | 20.0% | 7.39 | 4.40 |
| Account/Login | 4 | 6.7% | 75.0% | 75.0% | 25.0% | 5.41 | 4.25 |
| App Setup | 4 | 6.7% | 100.0% | 100.0% | 0.0% | 4.25 | 4.00 |
| Battery/Power | 3 | 5.0% | 100.0% | 0.0% | 0.0% | 2.95 | 4.33 |
| Sensor/Accessory Issue | 2 | 3.3% | 50.0% | 0.0% | 50.0% | 6.21 | 3.00 |

- **Connectivity/Wi-Fi (11), Setup & Installation (10), Device Offline (8) and Subscription/Billing (7)** make up 36 of 60 tickets (60.0%). The top three alone are 29 tickets (48.3%).
- **Device Offline** is the weakest category: 62.5% SLA, 25.0% FCR, 25.0% escalation. **Subscription/Billing** takes the longest on average (8.29h) and has the highest FCR gap outside Device Offline (28.6% FCR, 28.6% escalation).
- **Connectivity/Wi-Fi** has the highest volume but is not the worst performer: 81.8% SLA and 72.7% FCR. It is a training and self-service opportunity more than an escalation problem (9.1% escalated).
- **App Setup** (4 tickets) is the only category at 100% SLA, 100% FCR and zero escalations. Small n, but a good sign for the setup flow.

### 3. Escalations take twice as long and score lower on CSAT

- 11 tickets escalated (18.3%). Their average resolution is **12.91 hours** versus **4.64 hours** for non-escalated tickets, and average CSAT is **3.64 versus 4.37**.
- Escalations are spread thinly across categories: Subscription/Billing (2 of 7), Device Offline (2 of 8) and Setup & Installation (2 of 10) are the only categories with more than one, and single escalations appear in Connectivity/Wi-Fi, Motion Alerts, Video Quality, Account/Login and Sensor/Accessory Issue. The top two categories by escalation rate are Sensor/Accessory Issue (1 of 2) and Subscription/Billing (2 of 7, 28.6%) - both small samples.
- Escalation is not the same as an SLA breach. All 11 escalated tickets took more than 4 hours to resolve, but a Low (24-hour) or Medium (8-hour) ticket can be escalated and still meet its priority SLA.

### 4. Phone is two-thirds of the volume; Chat converts better on first contact

| Channel | Tickets | Share | SLA % | FCR % | Avg CSAT | Avg resolution (h) |
|---|---:|---:|---:|---:|---:|---:|
| Phone | 40 | 66.7% | 85.0% | **47.5%** | 4.15 | 6.44 |
| Chat | 16 | 26.7% | 81.25% (13 of 16) | **62.5%** | 4.38 | 6.20 |
| Email | 4 | 6.7% | 100.0% | 75.0% | 4.50 | 3.19 |
| **Total** | **60** | **100%** | **85.0%** | **53.3%** | **4.23** | **6.16** |

- Phone is the main channel (40 tickets) and has the lowest first-contact resolution at **47.5%**. Chat resolves **62.5%** of tickets on first contact and scores slightly higher on CSAT (4.38 vs 4.15).
- Email has the best FCR and SLA in the table, but there are only 4 email tickets - I would not set a channel strategy on that row yet.
- Chat's SLA is 13 of 16 tickets (81.25%); the report displays 81.3% (one decimal). It is the only channel below the 90% target.

### 5. Agent view: strong peers, one queue-only role and one night shift

| Agent | Team / shift | Tickets | SLA % | FCR % | Escalation % | Avg CSAT | Avg resolution (h) |
|---|---|---:|---:|---:|---:|---:|---:|
| Meena K | Tier 1 Voice / Day | 13 | **92.3%** | 53.8% | 7.7% | 4.38 | **4.60** |
| Farah S | Tier 1 Chat / Day | 15 | 86.7% | **66.7%** | 6.7% | **4.47** | 6.17 |
| Vivek T | Tier 1 Voice / Night | 13 | 84.6% | 53.8% | **23.1%** | 4.00 | 7.04 |
| Deepak R | Tier 1 Voice / Day | 16 | 81.3% | 50.0% | 18.8% | 4.25 | 6.34 |
| Nisha P | Tier 2 Escalations / Day | 3 | 66.7% | 0.0% (0 of 3)* | **100.0%** | 3.33 | 8.08 |
| **Total** | | **60** | **85.0%** | **53.3%** | **18.3%** | **4.23** | **6.16** |

\* Nisha P's FCR cell renders blank rather than 0.0% in the Agent Scorecard; see Limitations.

- **Meena K** has the highest SLA (92.3%, 12 of 13) and the fastest average resolution (4.60h).
- **Farah S** has the highest CSAT (4.47) and FCR (66.7%).
- **Vivek T** works the night shift and has the highest escalation rate among Tier 1 agents (23.1%, 3 of 13) with the lowest CSAT (4.00). That is worth a look at night-shift backup and escalation support, not a performance verdict on 13 tickets.
- **Deepak R** carries the highest volume (16 tickets); his SLA is 13 of 16 (81.25%, displayed as 81.3%).
- **Nisha P** works the Tier 2 Escalations queue. All three of her tickets were routed there as escalations, so her 100% escalation rate reflects routing, not performance. Three tickets is too small a sample to compare her with Tier 1 agents. Her 0.0% FCR renders as a blank cell.

### 6. Products: doorbells and indoor cameras dominate volume

- **Ring Video Doorbell** is the top product by tickets: 15 (25.0% of all tickets), with 100% SLA and 4.33 CSAT.
- **Ring Indoor Cam**: 11 tickets, 100% SLA, 4.64 CSAT (highest CSAT of the products with 5 or more tickets).
- **Ring Stick Up Cam** (10 tickets, 70.0% SLA, 4.20 CSAT) and **Ring Floodlight Cam** (9 tickets, 66.7% SLA, 3.89 CSAT) are the two products below target.
- **Ring Protect Plan** (9 tickets) has the weakest first-contact and escalation profile: 33.3% FCR, 33.3% escalation, 4.00 CSAT, 77.8% SLA. It is a subscription product, which fits the Subscription/Billing category pattern above.
- **Ring Battery Doorbell Plus** (4 tickets) and **Ring Alarm Kit** (2 tickets) are small samples; the Alarm Kit has 50.0% SLA and 3.00 CSAT.

### What I would take to the team huddle

1. **Do a daily 4-hour High/Critical check.** 6 of the 9 SLA breaches are High or Critical. A simple mid-shift check of tickets approaching 3 hours would target most of the SLA gap.
2. **Write a Device Offline and Subscription/Billing playbook.** These two categories combine low FCR (25.0% and 28.6%), high escalation (25.0% and 28.6%) and slow resolution (6.90h and 8.29h). They are the best candidates for a decision tree, billing explainer and clear escalation triggers.
3. **Protect the SLA-CSAT link.** Tickets that miss SLA average 3.00 CSAT versus 4.45 when met. Anything that protects high-priority resolution time protects the survey score too.
4. **Give Chat more of the simple how-to volume.** Phone carries 66.7% of tickets at 47.5% FCR; Chat resolves 62.5% on first contact. Test moving setup, connectivity and motion-alert how-to requests to Chat with the same articles.
5. **Pair the strongest coaches with the gaps.** Meena (SLA, speed) and Farah (FCR, CSAT) are the natural peer coaches; review night-shift backup for Vivek and the billing/offline workflows for the whole team.
6. **Add call reasons, reopen and handle-time fields to the extract.** The current dataset has one row per resolved ticket, so I can see what happened after the fact but cannot separate first response from follow-up, or see whether a ticket reopened. `CreatedHour` is already in the model for a future hour-of-day view.

---

## How I built it

### 1. Raw data

Three CSV files in [`data/`](./data):

| File | Rows | What it holds |
|---|---:|---|
| `support_tickets.csv` | 60 | Ticket ID, created and resolved timestamps, agent, channel, product, issue category, priority, status, resolution hours, CSAT (1-5), escalated (Yes/No), first contact resolution (Yes/No) |
| `agents.csv` | 5 | Agent name, team, shift and location |
| `date_dimension.csv` | 61 | Calendar from 1 Oct 2026 to 30 Nov 2026 with year, quarter, month, sort keys and week number |

All 60 tickets are `Resolved`, every ticket has a CSAT score, and every day from 5 Oct to 4 Nov 2026 has at least one ticket. The first ticket is `TCK0001` on 5 Oct and the last is `TCK0060` on 4 Nov.

### 2. Power Query (M) preparation

The query is in [`power-query/SupportTickets_Clean.pq`](./power-query/SupportTickets_Clean.pq) and matches the `FactTickets` partition.

```m
AddCreatedDateOnly = Table.AddColumn(Typed, "CreatedDateOnly", each Date.From([CreatedDate]), type date),
AddCreatedHour = Table.AddColumn(AddCreatedDateOnly, "CreatedHour", each Time.Hour(Time.From([CreatedDate])), Int64.Type),
AddCSATFlag = Table.AddColumn(AddCreatedHour, "CSATFlag", each if [CSAT] >= 4 then 1 else 0, Int64.Type),
AddEscFlag = Table.AddColumn(AddCSATFlag, "EscalatedFlag", each if [Escalated] = "Yes" then 1 else 0, Int64.Type),
AddFCRFlag = Table.AddColumn(AddEscFlag, "FCRFlag", each if [FirstContactResolution] = "Yes" then 1 else 0, Int64.Type),
AddSLATargetHours = Table.AddColumn(AddFCRFlag, "SLATargetHours", each if [Priority] = "Critical" or [Priority] = "High" then 4 else if [Priority] = "Medium" then 8 else 24, Int64.Type),
AddSLAMetFlag = Table.AddColumn(AddSLATargetHours, "SLAMetFlag", each if [ResolutionHours] <= [SLATargetHours] then 1 else 0, Int64.Type)
```

- `CreatedDateOnly` lets a timestamp column join to the daily date table in Power BI.
- `CSATFlag` is the top-box flag (`CSAT >= 4`), `EscalatedFlag` and `FCRFlag` turn the Yes/No strings into 1/0 so measures can filter on them.
- The business rule **Escalated = Yes always has First Contact Resolution = No** holds for all 60 rows and is checked by the repository test script.
- `SLATargetHours` and `SLAMetFlag` are calculated once in M, so every measure and visual uses the same priority targets: Critical/High 4h, Medium 8h, Low 24h.

### 3. Data model

```mermaid
erDiagram
    DimDate ||--o{ FactTickets : "CreatedDateOnly"
    DimAgent ||--o{ FactTickets : "AgentID"
    DimDate {
        date Date PK
        int Year
        string Quarter
        string MonthName
        int MonthNumber
        string MonthYear
        int MonthYearSort
        int WeekOfYear
    }
    DimAgent {
        string AgentID PK
        string AgentName
        string Team
        string Shift
        string Location
    }
    FactTickets {
        string TicketID PK
        datetime CreatedDate
        datetime ResolvedDate
        string AgentID FK
        string Channel
        string Product
        string IssueCategory
        string Priority
        string Status
        double ResolutionHours
        int CSAT
        string Escalated
        string FirstContactResolution
        date CreatedDateOnly FK
        int CreatedHour
        int CSATFlag
        int EscalatedFlag
        int FCRFlag
        int SLATargetHours
        int SLAMetFlag
    }
```

- `FactTickets` has two single-direction many-to-one relationships: to `DimDate` on `CreatedDateOnly` and to `DimAgent` on `AgentID`.
- `DimDate` is the marked date table; `MonthNumber` and `MonthYearSort` are hidden sort keys.
- `AgentID` is hidden on the fact table. `CreatedDateOnly`, `CSATFlag`, `EscalatedFlag`, `FCRFlag` and `SLAMetFlag` are hidden helper columns.
- Channel, Product, Issue Category, Priority and Status stay on the fact table as degenerate dimensions. At 60 rows per month, separate dimension tables would add joins without making the model easier to use. If the report grew to several months and products, I would split Product and Issue Category into their own tables.
- Desktop adds `LocalDateTable_*` hierarchies for `CreatedDate` and `ResolvedDate` when it saves the model; the report uses `CreatedDateOnly` for the date relationship and the daily trend.

Relationships are in [`relationships.tmdl`](./RingSupportAnalytics.SemanticModel/definition/relationships.tmdl).

### 4. DAX measures

All 16 measures are in [`_Measures.tmdl`](./RingSupportAnalytics.SemanticModel/definition/tables/_Measures.tmdl) and [`dax/measures.dax`](./dax/measures.dax).

| Measure | Format | What it does |
|---|---|---|
| `Total Tickets` | `#,0` | `COUNTROWS ( FactTickets )` |
| `Resolved Tickets` | `#,0` | Tickets with `Status = "Resolved"` |
| `SLA Met Tickets` | `#,0` | Tickets with `SLAMetFlag = 1` |
| `SLA Breached Tickets` | `#,0` | Total tickets minus SLA met |
| `SLA Compliance %` | `0.0%` | SLA met / total tickets |
| `Avg Resolution Hours` | `0.00` | Average `ResolutionHours` |
| `Escalated Tickets` | `#,0` | Tickets with `EscalatedFlag = 1` |
| `Escalation Rate %` | `0.0%` | Escalated tickets / total tickets |
| `FCR Tickets` | `#,0` | Tickets with `FCRFlag = 1` |
| `First Contact Resolution %` | `0.0%` | FCR tickets / total tickets |
| `Avg CSAT` | `0.00` | Average CSAT score |
| `CSAT Top Box % (4-5)` | `0.0%` | Tickets with `CSATFlag = 1` / total tickets |
| `Avg CSAT When SLA Met` | `0.00` | Average CSAT where `SLAMetFlag = 1` |
| `Avg CSAT When SLA Missed` | `0.00` | Average CSAT where `SLAMetFlag = 0` |
| `Tickets per Active Day` | `0.00` | Total tickets / distinct `CreatedDateOnly` values |
| `SLA Target %` | `0.0%` | Constant 0.90 used for the SLA target line and cards |

Three measures worth showing in full:

```dax
SLA Compliance % = DIVIDE ( [SLA Met Tickets], [Total Tickets], 0 )

Avg CSAT When SLA Missed =
CALCULATE ( [Avg CSAT], FactTickets[SLAMetFlag] = 0 )

Tickets per Active Day =
DIVIDE ( [Total Tickets], DISTINCTCOUNT ( FactTickets[CreatedDateOnly] ), 0 )
```

`Tickets per Active Day` uses `DISTINCTCOUNT` on the date column rather than counting calendar rows, so it stays a true per-active-day rate if a later extract has days with no tickets.

### 5. Report design

| Page | What is on it | Why it is there |
|---|---|---|
| **Support Operations Overview** | 5 KPI cards (SLA compliance, total tickets, average resolution, FCR, average CSAT); SLA compliance by priority against the 90% line; daily ticket volume; ticket volume share by channel donut; channel performance table; slicers for Priority, Channel and Agent | The daily huddle view: target, pace and where the work came from |
| **Issue Drivers & Pareto** | 5 cards (escalated tickets, escalation rate, SLA breached, CSAT when SLA met, CSAT when SLA missed); ticket volume by issue category; SLA compliance by issue category; product support scorecard; ticket priority mix donut; slicers for Product, Issue Category and Escalated | Shows what is driving contacts and which categories break SLA |
| **Agent & Channel Performance** | 5 cards (CSAT top box, FCR, average resolution, SLA met tickets, tickets per active day); agent scorecard; resolved-on-first-contact donut; SLA compliance by agent; FCR by channel; slicers for Team, Shift and Channel | Supports one-to-ones and channel/coaching decisions |

A few choices behind the pages:

- Cards on the overview are ordered left to right as **SLA -> volume -> speed -> FCR -> CSAT**, the order a team lead typically scans.
- The **SLA by Priority** column chart carries the 90% target in its title and labels every bar with its percentage, so a viewer can see that Medium (92.0%) and Low (92.3%) pass while High (75.0%) does not.
- The **Issue Drivers** page sorts issue categories by ticket volume high to low and puts SLA compliance next to it. It is a Pareto-style layout; it does not draw a cumulative percentage line (see Limitations).
- The **Agent Scorecard** is a table, not a bar chart, because it carries six measures per person and supports sorting. **SLA by Agent** and **FCR by Channel** provide the quick visual comparisons.
- Slicers are checkbox lists for short lists (priority, channel, agent, product, escalated, team, shift) and a dropdown for the ten-value Issue Category; every page starts with all values selected.

### 6. SQL scripts

[`sql/support_analysis.sql`](./sql/support_analysis.sql) contains three SQL Server queries for teams that keep the same tables in a database: the ticket fact extract with priority-based SLA flags, a daily support KPI summary, and an issue-category Pareto query.

The Power BI files read the CSV files directly. The SQL has not been executed against a live database in this repository.

---

## Data dictionary

### `FactTickets` (60 rows)

| Column | Type | Source | Notes |
|---|---|---|---|
| `TicketID` | Text | CSV | Key, e.g. `TCK0001` |
| `CreatedDate` | Date/time | CSV | Ticket creation timestamp (`yyyy-mm-dd hh:nn`) |
| `ResolvedDate` | Date/time | CSV | Resolution timestamp |
| `AgentID` | Text | CSV | Hidden key to `DimAgent` |
| `Channel` | Text | CSV | Phone, Chat or Email |
| `Product` | Text | CSV | Ring product or plan |
| `IssueCategory` | Text | CSV | 10 categories, e.g. Connectivity/Wi-Fi, Device Offline |
| `Priority` | Text | CSV | Critical, High, Medium or Low |
| `Status` | Text | CSV | All 60 rows are `Resolved` |
| `ResolutionHours` | Decimal | CSV | Hours from created to resolved |
| `CSAT` | Whole number | CSV | 1-5 survey score |
| `Escalated` | Text | CSV | Yes / No |
| `FirstContactResolution` | Text | CSV | Yes / No |
| `CreatedDateOnly` | Date | Power Query | Date part of `CreatedDate`; joins to `DimDate`. Hidden |
| `CreatedHour` | Whole number | Power Query | Hour (0-23) of `CreatedDate`; not plotted yet |
| `CSATFlag` | Whole number | Power Query | 1 if `CSAT >= 4`, else 0. Hidden |
| `EscalatedFlag` | Whole number | Power Query | 1 if `Escalated = "Yes"`. Hidden |
| `FCRFlag` | Whole number | Power Query | 1 if `FirstContactResolution = "Yes"`. Hidden |
| `SLATargetHours` | Whole number | Power Query | 4 for Critical/High, 8 for Medium, 24 for Low |
| `SLAMetFlag` | Whole number | Power Query | 1 if `ResolutionHours <= SLATargetHours`. Hidden |

### Dimension tables

| Table | Columns | Notes |
|---|---|---|
| `DimAgent` (5 rows) | `AgentID`, `AgentName`, `Team`, `Shift`, `Location` | 3 Tier 1 Voice (2 Day, 1 Night), 1 Tier 1 Chat (Day), 1 Tier 2 Escalations (Day); all Chennai |
| `DimDate` (61 rows) | `Date`, `Year`, `Quarter`, `MonthName`, `MonthNumber`, `MonthYear`, `MonthYearSort`, `WeekOfYear` | Marked date table; hidden sort keys; tickets cover 5 Oct - 4 Nov 2026 |

---

## Project files

| Path | What it is |
|---|---|
| `RingSupportAnalytics.pbix` | Real Power BI Desktop file, saved from Desktop with data loaded (opens offline) |
| `RingSupportAnalytics.pbip` + `.Report/` + `.SemanticModel/` | Power BI Project source: PBIR report pages and TMDL semantic model |
| `data/` | Three CSV files (simulated) |
| `power-query/SupportTickets_Clean.pq` | Power Query M for `FactTickets` |
| `dax/measures.dax` | All DAX measures in one readable file |
| `sql/support_analysis.sql` | SQL Server extraction and validation queries |
| `documentation/dashboard-preview.png` | Support Operations Overview screenshot |
| `documentation/issue-drivers.png` | Issue Drivers & Pareto screenshot |
| `documentation/agent-performance.png` | Agent & Channel Performance screenshot |
| `documentation/kpi-summary.json` | Machine-readable KPI output from the CSVs |
| `documentation/case-study.md` | Longer case study: context, decisions and reflection |

---

## Open and refresh the report

### Option A - just look at it

Open **`RingSupportAnalytics.pbix`** in Power BI Desktop. The data is already loaded, so all three pages render without path setup. The screenshots in this README come from that file.

### Option B - inspect or edit the source

1. Open **`RingSupportAnalytics.pbip`** in Power BI Desktop.
2. The model reads CSVs through the text parameter **`pDataFolder`**, currently set to my local folder:
   `C:/Users/Administrator/OneDrive/Documents/Default Project/portfolio/project-3-ring-support-analytics/data/`
3. Change it to your copy of `data/` in **Transform data -> Manage Parameters**, or edit `expression pDataFolder` in `RingSupportAnalytics.SemanticModel/definition/expressions.tmdl` while Desktop is closed. Keep the trailing slash.
4. Click **Home -> Refresh**. If a banner says some tables have incomplete data, do not use the banner's refresh link; use the **Refresh** button on the Home ribbon. Accept any prompt about external changes or applying pending changes, then check that the cards populate.
5. Expected row counts after refresh: `FactTickets` 60, `DimAgent` 5, `DimDate` 61. With no filters, the overview cards should read 85.0% SLA compliance, 60 tickets, 6.16 average resolution hours, 53.3% FCR and 4.23 average CSAT.

Desktop may add `LocalDateTable_*`, `DateTableTemplate_*` and `cultures/en-US.tmdl` files when it saves a PBIP; those are normal and already in the committed model.

### Verify the numbers yourself

From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Measure-KPIs.ps1 -Check
```

This recomputes the KPIs from the CSVs and compares them with `documentation/kpi-summary.json`. The wider repository checks live in [`tools/Test-Portfolio.ps1`](../tools/Test-Portfolio.ps1).

---

## Limitations

- The data is simulated for portfolio purposes. It is shaped like a CRM ticket export, not copied from one.
- 60 tickets over 31 days is a small sample. Per-agent counts are 3 to 16 tickets and per-category counts are 2 to 11, so individual percentages are volatile. Treat the agent and category tables as prompts for a conversation, not as performance ratings.
- Only resolved tickets are in the extract. There is no open backlog, reopen flag, first-response time, handle time or call-reason text.
- Nisha P's three tickets are all Tier 2 Escalations queue items. Her row is useful for showing queue routing, not for comparing her with Tier 1 agents.
- A few cells in the Product and Agent tables render as blank rather than 0.0%: `Escalation Rate %` is blank for groups with zero escalations (Ring Indoor Cam, Ring Battery Doorbell Plus) and `First Contact Resolution %` is blank for groups with zero first-contact resolutions (Ring Alarm Kit, and Nisha P's row). The underlying measures return blank for empty filtered counts. For a production report I would wrap those measures in `COALESCE ( ..., 0 )` so every table cell reads 0.0%.
- The page called "Issue Drivers & Pareto" sorts categories by volume and does not include a cumulative % line. With only 60 tickets and 10 categories, I would add the cumulative line once there are several months of data.
- Agent names are fictional initials-style labels. The report is support operations analytics only; it contains no sales, revenue or customer-account data.

---

## Links

- [Case study](./documentation/case-study.md)
- [KPI summary JSON](./documentation/kpi-summary.json)
- [Portfolio home](../README.md)
